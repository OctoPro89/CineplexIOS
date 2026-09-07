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
    
    NSMutableDictionary<NSNumber *, CineplexFile *> *oldFilesByID = [NSMutableDictionary dictionary];

    for (CineplexFile *file in item.files)
    {
        oldFilesByID[@(file.fileID)] = file;
    }

    for (CineplexFile *updatedFile in updated.files)
    {
        CineplexFile *oldFile = oldFilesByID[@(updatedFile.fileID)];

        if (oldFile)
        {
            updatedFile.downloadAvailable = oldFile.downloadAvailable;
        }
    }

    return updated;
}

@end
