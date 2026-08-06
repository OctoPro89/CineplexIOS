//
//  LibraryItemDetailViewController.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <UIKit/UIKit.h>
#import "LibraryItemDetailViewController.h"
#import "CineplexLibraryItem.h"
#import "CineplexFile.h"
#import "CineplexAPIClient.h"
#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>

@interface LibraryItemDetailViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) CineplexLibraryItem *item;

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIImageView *posterView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *metadataLabel;
@property (nonatomic, strong) UILabel *airDateLabel;
@property (nonatomic, strong) UILabel *episodesTitleLabel;
@property (nonatomic, strong) UITableView *episodesTableView;
@property (nonatomic, strong) UILabel *overviewLabel;
@property (nonatomic, strong) AVPlayer *player;

@end


@implementation LibraryItemDetailViewController


- (instancetype)initWithItem:(CineplexLibraryItem *)item
{
    self = [super init];

    if (self)
    {
        _item = item;
    }

    return self;
}


- (void)viewDidLoad
{
    [super viewDidLoad];

    self.view.backgroundColor = UIColor.blackColor;
    self.title = self.item.title;

    [self setupViews];
    [self configureViews];
}


- (void)setupViews
{
    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;

    [self.view addSubview:self.scrollView];

    self.posterView = [[UIImageView alloc] init];
    self.posterView.translatesAutoresizingMaskIntoConstraints = NO;
    self.posterView.contentMode = UIViewContentModeScaleAspectFill;
    self.posterView.clipsToBounds = YES;
    self.posterView.backgroundColor = UIColor.darkGrayColor;

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.textColor = UIColor.whiteColor;
    self.titleLabel.font = [UIFont boldSystemFontOfSize:28];
    self.titleLabel.numberOfLines = 0;

    self.metadataLabel = [[UILabel alloc] init];
    self.metadataLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.metadataLabel.textColor = UIColor.lightGrayColor;
    self.metadataLabel.font = [UIFont systemFontOfSize:16];

    self.airDateLabel = [[UILabel alloc] init];
    self.airDateLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.airDateLabel.textColor = UIColor.lightGrayColor;
    self.airDateLabel.font = [UIFont systemFontOfSize:16];
    
    self.episodesTitleLabel = [[UILabel alloc] init];
    self.episodesTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.episodesTitleLabel.textColor = UIColor.whiteColor;
    self.episodesTitleLabel.font = [UIFont boldSystemFontOfSize:22];
    self.episodesTitleLabel.text = @"Episodes";

    self.overviewLabel = [[UILabel alloc] init];
    self.overviewLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.overviewLabel.textColor = UIColor.whiteColor;
    self.overviewLabel.font = [UIFont systemFontOfSize:16];
    self.overviewLabel.numberOfLines = 0;
    
    self.episodesTableView = [[UITableView alloc] init];
    self.episodesTableView.translatesAutoresizingMaskIntoConstraints = NO;

    self.episodesTableView.backgroundColor = UIColor.blackColor;
    self.episodesTableView.dataSource = self;
    self.episodesTableView.delegate = self;

//    [self.episodesTableView registerClass:UITableViewCell.class forCellReuseIdentifier:@"EpisodeCell"];

    UIView *content = [[UIView alloc] init];
    content.translatesAutoresizingMaskIntoConstraints = NO;

    [self.scrollView addSubview:content];

    [content addSubview:self.posterView];
    [content addSubview:self.titleLabel];
    [content addSubview:self.metadataLabel];
    [content addSubview:self.airDateLabel];
    [content addSubview:self.episodesTitleLabel];
    [content addSubview:self.episodesTableView];
    [content addSubview:self.overviewLabel];

    [NSLayoutConstraint activateConstraints:@[

        // Scroll view
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        // Content container
        [content.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor],
        [content.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor],
        [content.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor],
        [content.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor],

        // Force content width to screen width
        [content.widthAnchor constraintEqualToAnchor:self.view.widthAnchor],

        // Poster
        [self.posterView.topAnchor constraintEqualToAnchor:content.topAnchor constant:20],
        [self.posterView.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [self.posterView.widthAnchor constraintEqualToConstant:220],
        [self.posterView.heightAnchor constraintEqualToConstant:330],

        // Title
        [self.titleLabel.topAnchor constraintEqualToAnchor:self.posterView.bottomAnchor constant:20],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],

        // Metadata
        [self.metadataLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:10],
        [self.metadataLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.metadataLabel.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],


        [self.airDateLabel.topAnchor constraintEqualToAnchor:self.metadataLabel.bottomAnchor constant:6],
        [self.airDateLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.airDateLabel.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],

        // Overview
        [self.overviewLabel.topAnchor constraintEqualToAnchor:self.airDateLabel.bottomAnchor constant:25],
        [self.overviewLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.overviewLabel.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],
        [self.overviewLabel.bottomAnchor constraintEqualToAnchor:self.episodesTitleLabel.topAnchor constant:-20],
        
        [self.episodesTitleLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.episodesTitleLabel.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],

        [self.episodesTableView.topAnchor constraintEqualToAnchor:self.episodesTitleLabel.bottomAnchor constant:10],
        [self.episodesTableView.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.episodesTableView.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],
        [self.episodesTableView.heightAnchor constraintEqualToConstant:500],

        [self.episodesTableView.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-30]
    ]];
}


- (void)configureViews
{
    self.titleLabel.text = self.item.title;


    if (self.item.numSeasons > 0)
    {
        self.metadataLabel.text =
        [NSString stringWithFormat:@"%ld Season%s • %ld Episodes",
         (long)self.item.numSeasons,
         self.item.numSeasons > 1 ? "s" : "",
         (long)self.item.files.count];
        self.airDateLabel.text = [NSString stringWithFormat:@"Aired: %@", self.item.beginAirDate];
    }
    else
    {
        self.metadataLabel.text = self.item.beginAirDate;
    }


    self.overviewLabel.text = @"No description available.";

    NSURL *url = [[CineplexAPIClient sharedClient] posterURLForItem:self.item];

    [[[NSURLSession sharedSession]
      dataTaskWithURL:url
      completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
      {
          if (!data)
              return;

          UIImage *image = [UIImage imageWithData:data];

          dispatch_async(dispatch_get_main_queue(), ^{
              self.posterView.image = image;
          });

      }] resume];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return self.item.files.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"EpisodeCell"];
    if (!cell)
    {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"EpisodeCell"];
    }
    CineplexFile *file = self.item.files[indexPath.row];

    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.backgroundColor = UIColor.blackColor;
    cell.textLabel.textColor = UIColor.lightGrayColor;
    cell.textLabel.font = [cell.textLabel.font fontWithSize:12];
    cell.detailTextLabel.font = [cell.textLabel.font fontWithSize:15];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.numberOfLines = 0;

//    NSString *filename = [self displayFilename:file.path];
    cell.textLabel.text = [NSString stringWithFormat:@"Season %ld Episode %ld", (long)file.season, (long)file.episode];
    cell.detailTextLabel.text = file.title;// filename;

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    CineplexFile *file = self.item.files[indexPath.row];
    [self playFile:file];
}

- (void)playFile:(CineplexFile *)file
{
    if (!file)
        return;

    NSString *extension = file.path.pathExtension.lowercaseString;
    NSArray *supportedExtensions = @[@"mp4", @"m4v", @"mov"];

    if (![supportedExtensions containsObject:extension])
    {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Unsupported Format"
                                                      message:[NSString stringWithFormat:@".%@ files need to be remuxed before playing.", extension]
                                                      preferredStyle:UIAlertControllerStyleAlert];

        [alert addAction:[UIAlertAction actionWithTitle:@"Cancel"
                                        style:UIAlertActionStyleCancel
                                        handler:nil]];

        [alert addAction:[UIAlertAction actionWithTitle:@"Remux"
                                        style:UIAlertActionStyleDefault
                                        handler:nil]];

        [self presentViewController:alert animated:YES completion:nil];
        return;
    }

    NSURL *streamURL = [[CineplexAPIClient sharedClient] getItemStreamURL:file];
    if (!streamURL)
        return;

    self.player = [AVPlayer playerWithURL:streamURL];

    AVPlayerViewController *playerVC = [[AVPlayerViewController alloc] init];
    playerVC.player = self.player;

    [self presentViewController:playerVC
                       animated:YES
                     completion:^{
        [self.player play];
    }];
}

- (NSString *)displayFilename:(NSString *)path
{
    NSString *filename = path.lastPathComponent;

    if (filename.length > 40)
    {
        filename = [[filename substringToIndex:37] stringByAppendingString:@"..."];
    }

    return filename;
}

@end
