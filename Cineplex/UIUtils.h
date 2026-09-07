//
//  UIUtils.h
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#ifndef UIUtils_h
#define UIUtils_h

#import <UIKit/UIKit.h>

@interface UIUtils : NSObject

+ (void)loadImageFromURL:(NSURL *)url withCacheId:(uint64_t)cacheId completion:(void (^)(UIImage *image))completion;
+ (NSString *)sanitizeFilename:(NSString *)filename;

@end

#endif /* UIUtils_h */
