//
//  UIUtils.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <Foundation/Foundation.h>
#import "UIUtils.h"

@implementation UIUtils

+ (void)loadImageFromURL:(NSURL *)url completion:(void (^)(UIImage *image))completion
{
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        UIImage *image = nil;

        if (!error && data) {
            image = [UIImage imageWithData:data];
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            completion(image);
        });
    }];

    [task resume];
}

@end
