//
//  CineplexAPIClient.h
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#ifndef CineplexAPIClient_h
#define CineplexAPIClient_h

#import "CineplexFile.h"
#import "CineplexLibraryItem.h"

@interface CineplexAPIClient : NSObject

@property (nonatomic, copy) NSString *serverURL;

+ (instancetype)sharedClient;

typedef void (^CineplexServerPingCompletion)(BOOL error);
//typedef void (^CineplexRemuxMediaCompletion)(NSError *);
typedef void (^CineplexServerRemuxStatusCompletion)(BOOL error, float progress);
typedef void (^CineplexServerTmdbStatusCompletion)(BOOL error);
typedef void (^CineplexItemsCompletion)(NSArray<CineplexLibraryItem *> *items, NSError *error);
typedef void (^CineplexTmdbPosterCompletion)(NSURL *);
typedef void (^CineplexRemuxProgressCallback)(float progress, NSString *state);
typedef void (^CineplexRemuxFileCompletion)(NSError *error);

- (void)pingServer:(CineplexServerPingCompletion)completion;
//- (void)remuxMedia:(uint64_t)mediaID withCompletionCallback:(CineplexRemuxMediaCompletion)completion;
- (void)getServerRemuxStatus:(CineplexServerRemuxStatusCompletion)completion;
- (void)getServerTmdbStatus:(CineplexServerTmdbStatusCompletion)completion;
- (void)getLibrary:(CineplexItemsCompletion)completion;
- (NSURL *)posterURLForItem:(CineplexLibraryItem *)item;
- (void)tmdbPosterURLForItem:(CineplexLibraryItem *)item withCompletionCallback:(CineplexTmdbPosterCompletion)completion;
- (NSURL *)getItemStreamURL:(CineplexFile *)file;
- (void)remuxFile:(CineplexFile *)file progress:(CineplexRemuxProgressCallback)progress completion:(CineplexRemuxFileCompletion)completion;

FOUNDATION_EXPORT NSNotificationName const CineplexLibraryDidUpdateNotification;

@end

#endif /* CineplexAPIClient_h */
