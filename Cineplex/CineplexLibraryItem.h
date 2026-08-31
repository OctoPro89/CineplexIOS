//
//  CineplexLibraryItem.h
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#ifndef CineplexLibraryItem_h
#define CineplexLibraryItem_h

@class CineplexFile;

@interface CineplexLibraryItem : NSObject

@property (nonatomic) uint64_t itemID;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *beginAirDate;
@property (nonatomic, copy) NSString *desc;
@property (nonatomic) NSInteger numSeasons;
@property (nonatomic, strong) NSArray<CineplexFile *> *files;

// not from server
@property (nonatomic) NSInteger libraryIndex;

+ (CineplexLibraryItem *)updateFromServerDatabase:(CineplexLibraryItem *)item fromDatabaseItem:(CineplexLibraryItem *)dbItem;

@end

#endif /* CineplexLibraryItem_h */
