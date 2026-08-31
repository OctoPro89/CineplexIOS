//
//  CineplexLibraryItem.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <Foundation/Foundation.h>
#import "CineplexLibraryItem.h"
#import "CineplexFile.h"

@implementation CineplexLibraryItem

+ (CineplexLibraryItem *)updateFromServerDatabase:(CineplexLibraryItem *)item fromDatabaseItem:(CineplexLibraryItem *)dbItem;
{
//     assert(item.itemID == dbItem.itemID)
    if (item.itemID != dbItem.itemID) { return item; }
    CineplexLibraryItem *updated = [[CineplexLibraryItem alloc] init];
    updated.title = dbItem.title;
    updated.desc = dbItem.desc;
    updated.files = dbItem.files;
    updated.libraryIndex = dbItem.libraryIndex;
    updated.numSeasons = dbItem.numSeasons;
    updated.beginAirDate = dbItem.beginAirDate;
    updated.itemID = dbItem.itemID;
    
    int i = 0;
    for (i = 0; i < [updated.files count]; ++i)
    {
        if ([dbItem.files count] < i + 1)
        {
            // unknown item
            continue;
        }
        
        if (updated.files[i].fileID == item.files[i].fileID)
        {
            updated.files[i].downloadAvailable = item.files[i].downloadAvailable;
        }
    }
    return updated;
}

@end
