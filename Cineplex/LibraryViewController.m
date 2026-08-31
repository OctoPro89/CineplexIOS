//
//  LibraryViewController.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <Foundation/Foundation.h>
#import "LibraryViewController.h"
#import "CineplexAPIClient.h"
#import "CineplexFile.h"
#import "CineplexLibraryItem.h"
#import "CineplexPosterCell.h"
#import "LibraryItemDetailViewController.h"

@interface LibraryViewController () <UICollectionViewDataSource, UICollectionViewDelegate>

@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) NSArray<CineplexLibraryItem *> *items;

@end

@implementation LibraryViewController

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    self.title = @"Library";
    
    UIBarButtonItem *reloadButton = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self action:@selector(reloadIndex)];
    self.navigationItem.rightBarButtonItem = reloadButton;
    
    self.view.backgroundColor = UIColor.blackColor;

    [self setupCollectionView];
    [self loadLibrary];
    
    // become alerted by detail view controller if library gets updated after remux
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(libraryUpdated:) name:CineplexLibraryDidUpdateNotification object:nil];
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setupCollectionView
{
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];

    CGFloat padding = 16.0;
    CGFloat spacing = 16.0;

    NSInteger columns = 3;

    CGFloat availableWidth = self.view.bounds.size.width - (padding * 2) - (spacing * (columns - 1));
    CGFloat cardWidth = floor(availableWidth / columns);
    CGFloat cardHeight = cardWidth * 1.5 + 70.0;
    
    layout.itemSize = CGSizeMake(cardWidth, cardHeight);
    layout.minimumLineSpacing = 20;
    layout.minimumInteritemSpacing = 16;

    CGFloat totalCardsWidth = columns * cardWidth + (columns - 1) * layout.minimumInteritemSpacing;
    CGFloat sideInset = MAX((availableWidth - totalCardsWidth) / 2.0, 16.0);

    layout.sectionInset = UIEdgeInsetsMake(20, sideInset, 20, sideInset);

    self.collectionView = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = UIColor.blackColor;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[CineplexPosterCell class] forCellWithReuseIdentifier:@"PosterCell"];
    [self.view addSubview:self.collectionView];
}

- (void)loadLibrary
{
    [self reloadIndex];
}

- (void)reloadIndex
{
    [[CineplexAPIClient sharedClient] getLibrary:^(NSArray<CineplexLibraryItem *> *items, NSError *error)
    {
        NSString *documentsDirectory = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        NSString *filePath = [documentsDirectory stringByAppendingPathComponent:@"index.plist"];
        
        if (error)
        {
            const char *errorMsg = NULL;
            switch (error.code)
            {
                case -1009:
                    errorMsg = "Failed to fetch media database, server may be down or internet connection may be offline.";
                    break;
                case 3840:
                    errorMsg = "Failed to fetch media database, JSON parsing failed or malformed response received.";
                    break;
                default:
                    errorMsg = "Faield to fetch media database due to unknown error.";
                    break;
            }
            
            UIAlertController *alert =
            [UIAlertController
             alertControllerWithTitle:@"Server Error"
             message:[NSString stringWithUTF8String:errorMsg]
             preferredStyle:UIAlertControllerStyleAlert];
            
            NSLog(@"%@", error);
            
            [alert addAction:
             [UIAlertAction actionWithTitle:@"OK"
                            style:UIAlertActionStyleDefault
                            handler:nil]];

            [self presentViewController:alert animated:YES completion:^{
                NSMutableDictionary *index = [NSMutableDictionary dictionaryWithContentsOfFile:filePath];
                if (index && index[@"items"])
                {
                    UIAlertController *cacheAlert =
                    [UIAlertController
                     alertControllerWithTitle:@"Local cache"
                     message:@"Indexing file was found. Downloaded content will be available offline"
                     preferredStyle:UIAlertControllerStyleAlert];
                    
                    [cacheAlert addAction:
                     [UIAlertAction actionWithTitle:@"OK"
                                    style:UIAlertActionStyleDefault
                                    handler:nil]];
                    
                    [self presentViewController:cacheAlert animated:YES completion:nil];
                    
                    NSArray *savedItems = [self itemsFromIndex:index];
                    self.items = savedItems;
                    [self.collectionView reloadData];
                }
            }];
            
            return;
        }
        
        NSMutableDictionary *index = [NSMutableDictionary dictionaryWithContentsOfFile:filePath];
        if (index && index[@"items"])
        {
            NSMutableArray<CineplexLibraryItem *> *savedItems = [[self itemsFromIndex:index] mutableCopy];
            NSMutableArray<CineplexLibraryItem *> *updatedItems = [NSMutableArray arrayWithCapacity:[items count]];
            
            for (int i = 0; i < (int)[items count]; ++i)
            {
                if ([savedItems count] < i + 1)
                {
                    [savedItems addObject:items[i]];
                }
                if (savedItems[i].itemID != items[i].itemID) { continue; }
                [updatedItems addObject:[CineplexLibraryItem updateFromServerDatabase:savedItems[i] fromDatabaseItem:items[i]]];
            }
            
            self.items = [updatedItems copy];
            [self.collectionView reloadData];
            
            NSMutableArray *plistItems = [NSMutableArray array];
            for (CineplexLibraryItem *item in self.items)
            {
                NSMutableArray *plistFiles = [NSMutableArray array];
                for (CineplexFile *file in item.files)
                {
                    [plistFiles addObject:@{
                        @"fileID": @(file.fileID),
                        @"path": file.path,
                        @"title": file.title,
                        @"remuxAvailable": @(file.remuxAvailable),
                        @"downloadAvailable": @(file.downloadAvailable),
                        @"season": @(file.season),
                        @"episode": @(file.episode)
                    }];
                }
                
                [plistItems addObject:@{
                    @"itemID": @(item.itemID),
                    @"title": item.title,
                    @"beginAirDate": item.beginAirDate,
                    @"desc": item.desc,
                    @"numSeasons": @(item.numSeasons),
                    @"files": plistFiles,
                    @"libraryIndex": @(item.libraryIndex)
                }];
            }
            
            NSDictionary *newIndex = @{ @"version": @1, @"items": plistItems };
            if (![newIndex writeToFile:filePath atomically:YES])
            {
                UIAlertController *alert =
                [UIAlertController
                 alertControllerWithTitle:@"Cache Error"
                 message:@"Failed to save indexing file"
                 preferredStyle:UIAlertControllerStyleAlert];
                
                [alert addAction:
                 [UIAlertAction actionWithTitle:@"OK"
                                style:UIAlertActionStyleDefault
                                handler:nil]];
                
                [self presentViewController:alert animated:YES completion:nil];
            }
            
            return;
        }
        else
        {
            self.items = items;
            [self.collectionView reloadData];
        }

        NSMutableArray *plistItems = [NSMutableArray array];
        for (CineplexLibraryItem *item in items)
        {
            NSMutableArray *plistFiles = [NSMutableArray array];
            for (CineplexFile *file in item.files)
            {
                [plistFiles addObject:@{
                    @"fileID": @(file.fileID),
                    @"path": file.path,
                    @"title": file.title,
                    @"remuxAvailable": @(file.remuxAvailable),
                    @"season": @(file.season),
                    @"episode": @(file.episode)
                }];
            }
            
            [plistItems addObject:@{
                @"itemID": @(item.itemID),
                @"title": item.title,
                @"beginAirDate": item.beginAirDate,
                @"desc": item.desc,
                @"numSeasons": @(item.numSeasons),
                @"files": plistFiles,
                @"libraryIndex": @(item.libraryIndex)
            }];
        }
        
        NSDictionary *newIndex = @{ @"version": @1, @"items": plistItems };
        if (![newIndex writeToFile:filePath atomically:YES])
        {
            UIAlertController *alert =
            [UIAlertController
             alertControllerWithTitle:@"Cache Error"
             message:@"Failed to save indexing file"
             preferredStyle:UIAlertControllerStyleAlert];
            
            [alert addAction:
             [UIAlertAction actionWithTitle:@"OK"
                            style:UIAlertActionStyleDefault
                            handler:nil]];
            
            [self presentViewController:alert animated:YES completion:nil];
        }
    }];
}

- (NSArray *)itemsFromIndex:(NSDictionary *)index
{
    NSArray *savedItems = index[@"items"];
    NSMutableArray<CineplexLibraryItem *> *items = [[NSMutableArray alloc] init];
    for (NSDictionary *savedItem in savedItems)
    {
        CineplexLibraryItem *item = [[CineplexLibraryItem alloc] init];
        item.itemID = [savedItem[@"itemID"] unsignedLongLongValue];
        item.title = savedItem[@"title"];
        item.beginAirDate = savedItem[@"beginAirDate"];
        item.desc = savedItem[@"desc"];
        item.numSeasons = [savedItem[@"numSeasons"] integerValue];
//         libraryIndex doesn't matter here...
        
        NSMutableArray *files = [[NSMutableArray alloc] init];
        for (NSDictionary *savedFile in savedItem[@"files"])
        {
            CineplexFile *file = [[CineplexFile alloc] init];
            file.fileID = [savedFile[@"fileID"] unsignedLongLongValue];
            file.path = savedFile[@"path"];
            file.title = savedFile[@"title"];
            file.remuxAvailable = [savedFile[@"remuxAvailable"] boolValue];
            file.season = [savedFile[@"season"] integerValue];
            file.episode = [savedFile[@"episode"] integerValue];
            file.downloadAvailable = [savedFile[@"downloadAvailable"] boolValue];
            [files addObject:file];
        }
        
        item.files = files;
        [items addObject:item];
    }
    
    return [items copy];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
    return self.items.count;
}

- (__kindof UICollectionViewCell *) collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath
{
    CineplexPosterCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"PosterCell" forIndexPath:indexPath];
    CineplexLibraryItem *item = self.items[indexPath.item];
    [cell configureWithItem:item];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath
{
    CineplexLibraryItem *item = self.items[indexPath.item];
    item.libraryIndex = indexPath.item; // TODO: kinda jank
    LibraryItemDetailViewController *vc = [[LibraryItemDetailViewController alloc] initWithItem:item];
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)libraryUpdated:(NSNotification *)notification
{
    NSArray *items = notification.userInfo[@"items"];

    if (![items isKindOfClass:[NSArray class]])
        return;

    self.items = items;

    dispatch_async(dispatch_get_main_queue(), ^{
        [self.collectionView reloadData];
    });
}

@end
