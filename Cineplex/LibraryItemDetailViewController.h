//
//  LibraryItemDetailViewController.h
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#ifndef LibraryItemDetailViewController_h
#define LibraryItemDetailViewController_h

#import <UIKit/UIKit.h>

@class CineplexLibraryItem;

@interface LibraryItemDetailViewController : UIViewController <NSURLSessionDownloadDelegate>

- (instancetype)initWithItem:(CineplexLibraryItem *)item;

@end

#endif /* LibraryItemDetailViewController_h */
