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
}

- (void)setupCollectionView
{
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];

    layout.minimumLineSpacing = 16;
    layout.minimumInteritemSpacing = 12;

    CGFloat width = 140;
    CGFloat height = width * 1.5 + 70.0;
    layout.itemSize = CGSizeMake(width, height);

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
            UIAlertController *alert =
            [UIAlertController
             alertControllerWithTitle:@"Server Error"
             message:@"Failed to fetch media database, server may be down."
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

@end
