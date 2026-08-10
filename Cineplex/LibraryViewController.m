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
    [[CineplexAPIClient sharedClient] getLibrary:^(NSArray<CineplexLibraryItem *> *items, NSError *error)
    {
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
            
            [alert addAction:
             [UIAlertAction actionWithTitle:@"OK"
                            style:UIAlertActionStyleDefault
                            handler:nil]];

            [self presentViewController:alert animated:YES completion:nil];

            NSLog(@"%@", error);
            return;
        }

        self.items = items;
        [self.collectionView reloadData];
    }];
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
