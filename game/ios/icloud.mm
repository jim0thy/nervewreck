// Carries saves between the game and iCloud's key-value storage. tools/iphone.sh --icloud adds
// this to the end of the Xcode project's dummy.cpp. It knows nothing about Godot: cloud.gd
// leaves a file for it in the app's Documents folder, and it leaves one back.

#import <UIKit/UIKit.h>

static NSString *const NWKey = @"save";

@interface NWCloud : NSObject
@end

@implementation NWCloud

+ (void)load {
	[NSNotificationCenter.defaultCenter addObserver:self
										   selector:@selector(start)
											   name:UIApplicationDidFinishLaunchingNotification
											 object:nil];
}

+ (NSURL *)file:(NSString *)name {
	NSURL *folder = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
	return [folder URLByAppendingPathComponent:name];
}

+ (void)start {
	NSUbiquitousKeyValueStore *cloud = NSUbiquitousKeyValueStore.defaultStore;
	NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
	[center addObserver:self selector:@selector(changed:) name:NSUbiquitousKeyValueStoreDidChangeExternallyNotification object:cloud];
	[center addObserver:self selector:@selector(leaving) name:UIApplicationDidEnterBackgroundNotification object:nil];
	[center addObserver:self selector:@selector(back) name:UIApplicationWillEnterForegroundNotification object:nil];
	if (![cloud synchronize]) {
		NSLog(@"Nervewreck: iCloud is not available. Check the iCloud entitlement.");
	}
	[self receive];
	[NSTimer scheduledTimerWithTimeInterval:2 target:self selector:@selector(send) userInfo:nil repeats:YES];
}

// This can arrive on any thread.
+ (void)changed:(NSNotification *)note {
	NSInteger why = [note.userInfo[NSUbiquitousKeyValueStoreChangeReasonKey] integerValue];
	if (why == NSUbiquitousKeyValueStoreQuotaViolationChange) {
		NSLog(@"Nervewreck: the save is too big for iCloud.");
		return;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		[self receive];
	});
}

+ (void)back {
	[NSUbiquitousKeyValueStore.defaultStore synchronize];
	[self receive];
}

// The game has already written its last file, when the app stopped being in front.
+ (void)leaving {
	[self send];
	[NSUbiquitousKeyValueStore.defaultStore synchronize];
}

+ (void)receive {
	NSData *save = [NSUbiquitousKeyValueStore.defaultStore dataForKey:NWKey];
	if (save) {
		[save writeToURL:[self file:@"icloud-in.dat"] atomically:YES];
	}
}

+ (void)send {
	NSURL *file = [self file:@"icloud-out.dat"];
	NSData *save = [NSData dataWithContentsOfURL:file];
	if (save) {
		[NSUbiquitousKeyValueStore.defaultStore setData:save forKey:NWKey];
		[NSFileManager.defaultManager removeItemAtURL:file error:nil];
	}
}

@end
