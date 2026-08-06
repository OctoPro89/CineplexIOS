//
//  CineplexPosterCell.h
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#ifndef CineplexPosterCell_h
#define CineplexPosterCell_h

#import <UIKit/UIKit.h>

@class CineplexLibraryItem;

@interface CineplexPosterCell : UICollectionViewCell

- (void)configureWithItem:(CineplexLibraryItem *)item;

@end

#endif /* CineplexPosterCell_h */
