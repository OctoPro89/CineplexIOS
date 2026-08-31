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

@interface CineplexAPIClient : NSObject <NSURLSessionDownloadDelegate>

typedef void (^CineplexServerPingCompletion)(BOOL error);
//typedef void (^CineplexRemuxMediaCompletion)(NSError *);
typedef void (^CineplexServerRemuxStatusCompletion)(BOOL error, float progress);
typedef void (^CineplexServerTmdbStatusCompletion)(BOOL error);
typedef void (^CineplexItemsCompletion)(NSArray<CineplexLibraryItem *> *items, NSError *error);
typedef void (^CineplexTmdbPosterCompletion)(NSURL *);
typedef void (^CineplexRemuxProgressCallback)(float progress, NSString *state);
typedef void (^CineplexRemuxFileCompletion)(NSError *error);
typedef void (^CineplexDownloadProgressCallback)(NSURLSession *session, NSURLSessionDownloadTask *downloadTask, int64_t bytesWritten, int64_t totalBytesWritten, int64_t totalBytesExpectedToWrite);
typedef void (^CineplexDownloadFinishCallback)(NSURLSession *session, NSURLSessionDownloadTask *downloadTask, NSURL *location);

@property (nonatomic, copy) NSString *serverURL;
@property (nonatomic) BOOL downloadingFile;
@property (nonatomic) uint64_t downloadingFileID;
@property (nonatomic, assign) float currentDownloadProgress;
@property (nonatomic, copy) NSString *currentDownloadStatus;
@property (nonatomic) CineplexDownloadProgressCallback downloadProgressCallback;
@property (nonatomic) CineplexDownloadFinishCallback downloadFinishCallback;

+ (instancetype)sharedClient;

- (void)pingServer:(CineplexServerPingCompletion)completion;
//- (void)remuxMedia:(uint64_t)mediaID withCompletionCallback:(CineplexRemuxMediaCompletion)completion;
- (void)getServerRemuxStatus:(CineplexServerRemuxStatusCompletion)completion;
- (void)getServerTmdbStatus:(CineplexServerTmdbStatusCompletion)completion;
- (void)getLibrary:(CineplexItemsCompletion)completion;
- (NSURL *)posterURLForItem:(CineplexLibraryItem *)item;
- (void)tmdbPosterURLForItem:(CineplexLibraryItem *)item withCompletionCallback:(CineplexTmdbPosterCompletion)completion;
- (NSURL *)getItemStreamURL:(CineplexFile *)file;
- (void)remuxFile:(CineplexFile *)file progress:(CineplexRemuxProgressCallback)progress completion:(CineplexRemuxFileCompletion)completion;
- (void)startDownloadWithURL:(NSURL *)url withFileID:(uint64_t)fileID withProgressCallback:(CineplexDownloadProgressCallback)progressCallback withFinishCallback:(CineplexDownloadFinishCallback)finishCallback;

FOUNDATION_EXPORT NSNotificationName const CineplexLibraryDidUpdateNotification;

@end

#endif /* CineplexAPIClient_h */
