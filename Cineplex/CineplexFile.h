//
//  CineplexFile.h
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#ifndef CineplexFile_h
#define CineplexFile_h

@interface CineplexFile : NSObject

@property (nonatomic) uint64_t fileID;
@property (nonatomic, copy) NSString *path;
@property (nonatomic, copy) NSString *title;
@property (nonatomic) BOOL remuxAvailable;
@property (nonatomic) NSInteger season;
@property (nonatomic) NSInteger episode;

// not from server
@property (nonatomic) BOOL downloadAvailable;

@end

#endif /* CineplexFile_h */
