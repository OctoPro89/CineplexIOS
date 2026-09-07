//
//  UIUtils.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <Foundation/Foundation.h>
#import "UIUtils.h"

@implementation UIUtils

+ (NSURL *)imageCacheDirectory
{
    NSFileManager *fileManager = [NSFileManager defaultManager];

    NSURL *documentsURL = [fileManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *imageCacheURL = [documentsURL URLByAppendingPathComponent:@"Images" isDirectory:YES];

    if (![fileManager fileExistsAtPath:imageCacheURL.path])
    {
        NSError *error = nil;
        [fileManager createDirectoryAtURL:imageCacheURL withIntermediateDirectories:YES attributes:nil error:&error];
        if (error)
        {
            NSLog(@"Failed to create image cache directory: %@", error);
        }
    }

    return imageCacheURL;
}

+ (void)loadImageFromURL:(NSURL *)url withCacheId:(uint64_t)cacheId completion:(void (^)(UIImage *image))completion
{
    if (!url)
    {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil);
        });
        return;
    }

    NSURL *cacheDirectory = [self imageCacheDirectory];

    // TODO: not positive it's actually a jpg
    NSURL *cachedURL = [cacheDirectory URLByAppendingPathComponent:[NSString stringWithFormat:@"%llu.jpg", cacheId]];

    // Try disk cache first
    NSData *cachedData = [NSData dataWithContentsOfURL:cachedURL];

    if (cachedData)
    {
        UIImage *image = [UIImage imageWithData:cachedData];

        if (image)
        {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(image);
            });

            return;
        }
    }

    // Not cached, download it.
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        UIImage *image = nil;
        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;

        if (!error && data && httpResponse.statusCode == 200)
        {
            image = [UIImage imageWithData:data];

            if (image)
            {
                // Save the downloaded image for future offline use
                [data writeToURL:cachedURL atomically:YES];
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            completion(image);
        });
    }];

    [task resume];
}

+ (NSString *)sanitizeFilename:(NSString *)filename
{
    // get just the filename handling both Windows "\" and Unix "/" paths
    NSString *title = [filename stringByReplacingOccurrencesOfString:@"\\" withString:@"/"];
    return title.lastPathComponent;
}

@end
