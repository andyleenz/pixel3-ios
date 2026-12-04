/*
 * passadd - check a Wallet pass (.pkpass) and add it to the pass library without the UI.
 *
 *   passadd FILE.pkpass         PKPass initWithData (signature check), then PKPassLibrary add
 *   passadd FILE.pkpass check   only the PKPass check
 *   passadd - list              the pass library's passes (type id, serial, description)
 *
 * Prints PASSADD lines. Signed with passadd.ent (Wallet's own add-silently entitlement).
 *
 * Copyright (c) 2026 pixel3-ios. MIT licence.
 */
#import <Foundation/Foundation.h>
#import <PassKit/PassKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <stdio.h>
#include <string.h>

static void
list(void)
{
	NSArray<PKPass *> *ps = [[PKPassLibrary new] passes];
	printf("PASSADD: library has %lu passes\n", (unsigned long)ps.count);
	for (PKPass *p in ps)
		printf("PASSADD:   %s %s \"%s\"\n", p.passTypeIdentifier.UTF8String, p.serialNumber.UTF8String,
		    p.localizedDescription.UTF8String);
}

int
main(int argc, char **argv)
{
	if (argc < 2) {
		fprintf(stderr, "usage: passadd FILE.pkpass [check] | passadd - list\n");
		return 2;
	}
	@autoreleasepool {
		printf("PASSADD: library available %d\n", [PKPassLibrary isPassLibraryAvailable]);
		if (argc > 2 && strcmp(argv[2], "list") == 0) {
			list();
			return 0;
		}
		NSData *d = [NSData dataWithContentsOfFile:@(argv[1])];
		if (!d) {
			printf("PASSADD: cannot read %s\n", argv[1]);
			return 1;
		}
		NSError *e = nil;
		PKPass *p = [[PKPass alloc] initWithData:d error:&e];
		if (!p) {
			printf("PASSADD: invalid pass: %s\n", e.description.UTF8String);
			return 1;
		}
		printf("PASSADD: valid pass %s %s \"%s\" from %s\n", p.passTypeIdentifier.UTF8String,
		    p.serialNumber.UTF8String, p.localizedDescription.UTF8String, p.organizationName.UTF8String);
		if (argc > 2 && strcmp(argv[2], "check") == 0)
			return 0;
		PKPassLibrary *lib = [PKPassLibrary new];
		/* Wallet's private silent add, if this build has it; else the public add (which may want UI). */
		SEL s = NSSelectorFromString(@"addPassesSilently:withCompletionHandler:");
		dispatch_semaphore_t sem = dispatch_semaphore_create(0);
		__block long status = -1;
		if ([lib respondsToSelector:s]) {
			printf("PASSADD: addPassesSilently\n");
			void (^done)(BOOL) = ^(BOOL ok) { status = ok; dispatch_semaphore_signal(sem); };
			((void (*)(id, SEL, NSArray *, id))(void *)objc_msgSend)(lib, s, @[p], done);
		} else {
			unsigned n = 0;
			Method *m = class_copyMethodList([lib class], &n);
			for (unsigned i = 0; i < n; i++) {
				const char *nm = sel_getName(method_getName(m[i]));
				if (strstr(nm, "dd"))
					printf("PASSADD:   has %s\n", nm);
			}
			free(m);
			[lib addPasses:@[p] withCompletionHandler:^(PKPassLibraryAddPassesStatus st) {
				status = st;
				dispatch_semaphore_signal(sem);
			}];
		}
		if (dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC)))
			printf("PASSADD: no answer in 20 s\n");
		else
			printf("PASSADD: add status %ld\n", status);
		printf("PASSADD: in library %d\n", [lib containsPass:p]);
		list();
		return 0;
	}
}
