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
#import "UIUtils.h"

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
@property (nonatomic, strong) UILabel *progressStatusLabel;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) UIView *statusContainer;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) CineplexFile *currentDownload; // debatable whether weak or strong should be used
@property (nonatomic) BOOL remuxing; // TODO: move to CineplexAPI

- (void)downloadProgressCallback:(NSURLSession *)session withDownloadTask:(NSURLSessionDownloadTask *)downloadTask bytesWritten:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite;
- (void)downloadFinishCallback:(NSURLSession *)session withDownloadTask:(NSURLSessionDownloadTask *)downloadTask withLocation:(NSURL *)location;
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

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];

    CineplexAPIClient *client = [CineplexAPIClient sharedClient];

    // don't report that something is downloading in another item
    BOOL foundFile = false;
    for (NSUInteger i = 0; i < [self.item.files count]; ++i)
    {
        if (client.downloadingFileID == self.item.files[i].fileID)
        {
            foundFile = true;
            break;
        }
    }
    
    if (client.downloadingFile && foundFile /* client.remuxing */)
    {
        self.statusContainer.hidden = NO;
        self.progressView.progress = client.currentDownloadProgress;
        self.progressStatusLabel.text = client.currentDownloadStatus;

        self.currentDownload = nil;
        
        for (CineplexFile *candidate in self.item.files)
        {
            if (candidate.fileID == client.downloadingFileID)
            {
                self.currentDownload = candidate;
                break;
            }
        }
        
        if (self.currentDownload == nil)
        {
            [self showErrorDialog:@"Error" withMessage:@"Failed to find currently downloaded file in media list from server!"];
        }
        
        __weak typeof(self) weakSelf = self;
        client.downloadProgressCallback = ^(NSURLSession *session, NSURLSessionDownloadTask *downloadTask, int64_t bytesWritten, int64_t totalBytesWritten, int64_t totalBytesExpectedToWrite) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;
            [strongSelf downloadProgressCallback:session withDownloadTask:downloadTask bytesWritten:bytesWritten totalBytesWritten:totalBytesWritten totalBytesExpectedToWrite:totalBytesExpectedToWrite];
        };
        client.downloadFinishCallback = ^(NSURLSession *session, NSURLSessionDownloadTask *downloadTask, NSURL *location) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;
            [strongSelf downloadFinishCallback:session withDownloadTask:downloadTask withLocation:location];
        };
    }
    else
    {
        self.statusContainer.hidden = YES;
    }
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
    
    self.progressStatusLabel = [[UILabel alloc] init];
    self.progressStatusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressStatusLabel.textColor = UIColor.whiteColor;
    self.progressStatusLabel.font = [UIFont systemFontOfSize:15];

    self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.progressView.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressView.progress = 0.0;
    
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
    
    self.statusContainer = [[UIView alloc] init];
    self.statusContainer.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusContainer.hidden = !([CineplexAPIClient sharedClient].downloadingFile);

    [self.statusContainer addSubview:self.progressStatusLabel];
    [self.statusContainer addSubview:self.progressView];

    [content addSubview:self.statusContainer];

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
        [self.overviewLabel.bottomAnchor constraintEqualToAnchor:self.progressStatusLabel.topAnchor constant:-20],
        
        [self.progressStatusLabel.topAnchor constraintEqualToAnchor:self.statusContainer.topAnchor],
        [self.progressStatusLabel.leadingAnchor constraintEqualToAnchor:self.statusContainer.leadingAnchor],

        [self.progressView.topAnchor constraintEqualToAnchor:self.progressStatusLabel.bottomAnchor constant:10],
        [self.progressView.leadingAnchor constraintEqualToAnchor:self.statusContainer.leadingAnchor],
        [self.progressView.trailingAnchor constraintEqualToAnchor:self.statusContainer.trailingAnchor],
        [self.progressView.bottomAnchor constraintEqualToAnchor:self.statusContainer.bottomAnchor],
        
        [self.overviewLabel.bottomAnchor constraintEqualToAnchor:self.statusContainer.topAnchor constant:-20],
        [self.statusContainer.bottomAnchor constraintEqualToAnchor:self.episodesTitleLabel.topAnchor constant:-20],
        [self.statusContainer.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.statusContainer.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],
        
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
        self.metadataLabel.text = @"Movie";
        self.airDateLabel.text = [NSString stringWithFormat:@"Aired: %@", self.item.beginAirDate];
        self.episodesTitleLabel.hidden = true; // remove for movies
    }

    self.overviewLabel.text = [self.item.desc length] == 0 ? @"No description available." : self.item.desc;
    
    NSURL *url = [[CineplexAPIClient sharedClient] posterURLForItem:self.item];

    // UIUtils checks the local cache first then downloads if necessary
    [UIUtils loadImageFromURL:url withCacheId:self.item.itemID completion:^(UIImage *image) {
        if (image)
        {
            self.posterView.image = image;
            return;
        }

        // try tmdb
        [[CineplexAPIClient sharedClient] tmdbPosterURLForItem:self.item withCompletionCallback:^(NSURL *posterURL) {
            [UIUtils loadImageFromURL:posterURL withCacheId:self.item.itemID completion:^(UIImage *image) {
                if (image)
                {
                    self.posterView.image = image;
                }
            }];
        }];
    }];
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

    UIButton *downloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [downloadButton setImage:[UIImage systemImageNamed:@"arrow.down.circle"] forState:UIControlStateNormal];
    downloadButton.frame = CGRectMake(0, 0, 36, 36);
    [downloadButton addTarget:self action:@selector(downloadButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
//    cell.accessoryView = downloadButton;
    downloadButton.tag = file.fileID;
    
//    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.backgroundColor = UIColor.blackColor;
    cell.textLabel.textColor = UIColor.lightGrayColor;
    cell.textLabel.font = [cell.textLabel.font fontWithSize:12];
    cell.detailTextLabel.font = [cell.textLabel.font fontWithSize:15];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.numberOfLines = 0;

//    NSString *filename = [self displayFilename:file.path];
    if (file.season == 0 && file.episode == 0)
    {
        cell.textLabel.hidden = true;
    }
    else
    {
        cell.textLabel.text = [NSString stringWithFormat:@"Season %ld Episode %ld", (long)file.season, (long)file.episode];
    }
    cell.detailTextLabel.text = [UIUtils sanitizeFilename:file.title];// filename;
    
    // TODO: maybe should use if (file.remuxAvailable || file.downloadAvailable)
    if (file.remuxAvailable)
    {
        if (file.downloadAvailable)
        {
            [downloadButton setImage:[UIImage systemImageNamed:@"xmark.circle"] forState:UIControlStateNormal];
            downloadButton.tintColor = UIColor.systemRedColor;
        }
        else
        {
            [downloadButton setImage:[UIImage systemImageNamed:@"arrow.down.circle"] forState:UIControlStateNormal];
            downloadButton.tintColor = UIColor.systemBlueColor;
        }
        
        UILabel *statusLabel = [[UILabel alloc] init];
//        statusLabel.text = @"Remux Cached";
        statusLabel.text = file.downloadAvailable ? @"Downloaded" : @"Cached";
        statusLabel.textColor = UIColor.systemGreenColor;
        statusLabel.font = [UIFont boldSystemFontOfSize:11];
        [statusLabel sizeToFit];

        CGFloat spacing = 8.0;
        CGFloat totalWidth = statusLabel.frame.size.width + spacing + downloadButton.frame.size.width;
        CGFloat maxHeight = MAX(statusLabel.frame.size.height, downloadButton.frame.size.height);
        
        UIView *containerView = [[UIView alloc] init];
        containerView.frame = CGRectMake(0, 0, totalWidth, maxHeight);
        
        CGRect labelFrame = statusLabel.frame;
        labelFrame.origin.x = 0;
        labelFrame.origin.y = (maxHeight - labelFrame.size.height) / 2.0;
        statusLabel.frame = labelFrame;
        
        CGRect buttonFrame = downloadButton.frame;
        buttonFrame.origin.x = CGRectGetMaxX(statusLabel.frame) + spacing;
        buttonFrame.origin.y = (maxHeight - buttonFrame.size.height) / 2.0;
        downloadButton.frame = buttonFrame;
        
        [containerView addSubview:statusLabel];
        [containerView addSubview:downloadButton];
        
        cell.accessoryView = containerView;
    }
    else
    {
        cell.accessoryView = nil;
    }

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
    
    if (file.downloadAvailable)
    {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        NSArray *urls = [fileManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask];
        NSURL *documentsDirectoryURL = [urls firstObject];

        NSString *extension = file.path.pathExtension.lowercaseString;
        NSString *filename = file.title.pathExtension.length > 0 ? [UIUtils sanitizeFilename:file.title] : [NSString stringWithFormat:@"%@.%@", file.title, extension];
        NSURL *sourceURL = [documentsDirectoryURL URLByAppendingPathComponent:filename];
        
        // remove existing file if it already exists at the destination
        if (![fileManager fileExistsAtPath:sourceURL.path])
        {
            [self showErrorDialogRoot:@"Content Error" withMessage:[NSString stringWithFormat:@"Cannot find downloaded content '%@', falling back", sourceURL.path] withOkCompletion:^(UIAlertAction *_Nullable __strong _){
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

                    __weak typeof(self) weakSelf = self;
                    [alert addAction:[UIAlertAction actionWithTitle:@"Remux" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action)
                    {
                        [weakSelf startRemux:file];
                    }]];

                    [self presentViewController:alert animated:YES completion:nil];
                    return;
                }

                NSURL *streamURL = [[CineplexAPIClient sharedClient] getItemStreamURL:file];
                if (!streamURL)
                    return;

                self.player = [AVPlayer playerWithURL:streamURL];

                AVPlayerViewController *playerVC = [[AVPlayerViewController alloc] init];
                playerVC.player = self.player;

                [self presentViewController:playerVC animated:YES completion:^{
                    [self.player play];
                }];
            }];
        }
            
        self.player = [AVPlayer playerWithURL:sourceURL];

        AVPlayerViewController *playerVC = [[AVPlayerViewController alloc] init];
        playerVC.player = self.player;

        [self presentViewController:playerVC animated:YES completion:^{
            [self.player play];
        }];
        return;
    }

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

        __weak typeof(self) weakSelf = self;
        [alert addAction:[UIAlertAction actionWithTitle:@"Remux" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action)
        {
            [weakSelf startRemux:file];
        }]];

        [self presentViewController:alert animated:YES completion:nil];
        return;
    }

    NSURL *streamURL = [[CineplexAPIClient sharedClient] getItemStreamURL:file];
    if (!streamURL)
        return;

    self.player = [AVPlayer playerWithURL:streamURL];

    AVPlayerViewController *playerVC = [[AVPlayerViewController alloc] init];
    playerVC.player = self.player;

    [self presentViewController:playerVC animated:YES completion:^{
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

- (void)startRemux:(CineplexFile *)file
{
    self.remuxing = true;
    self.statusContainer.hidden = NO;
    self.statusContainer.alpha = 1.0;

    self.progressStatusLabel.text = @"Preparing video...";
    self.progressView.progress = 0;
    self.progressView.progressTintColor = UIColor.systemBlueColor;

    [[CineplexAPIClient sharedClient] remuxFile:file progress:^(float progress, NSString *state)
    {
        dispatch_async(dispatch_get_main_queue(), ^{
            self.progressView.progress = progress;
            self.progressStatusLabel.text = [NSString stringWithFormat:@"%@ %.0f%%", state, progress * 100];
        });

    } completion:^(NSError *error)
    {
         dispatch_async(dispatch_get_main_queue(), ^{
             self.remuxing = false;
             
             if (error)
             {
                 self.progressStatusLabel.text = @"Remux failed.";
                 self.progressView.progressTintColor = UIColor.redColor;
                 return;
             }

             self.progressView.progressTintColor = UIColor.systemGreenColor;
             [self.progressView setProgress:1.0 animated:YES];
             self.progressStatusLabel.text = @"Remux finished";

             dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                            dispatch_get_main_queue(), ^{
                 [UIView animateWithDuration:0.25 animations:^{
                     self.remuxing = false;
                     if (!self.currentDownload && !self.remuxing) // if a second download is started don't hide the view, same thing if remuxing
                     {
                         self.statusContainer.alpha = 0;
                     }
                 } completion:^(BOOL finished) {
                     if (self.currentDownload || self.remuxing)
                     {
                         self.statusContainer.alpha = 1.0;
                         self.statusContainer.hidden = NO;
                     }
                     else
                     {
                         self.statusContainer.hidden = YES;
                     }
                     
                     self.statusContainer.alpha = 1.0;

                     // DB *should* be rescanned by server, getting stream URL *should* return remuxed one.
                     // However client-side data needs to be rescanned so that file extensions match current etc
                     [[CineplexAPIClient sharedClient] getLibrary:^(NSArray *items, NSError *error)
                     {
                         if (error) { return; }
                         
                         // TODO: maybe optimize
                         CineplexLibraryItem *updatedItem = nil;
                         for (CineplexLibraryItem *item in items)
                         {
                             if (item.itemID == self.item.itemID)
                             {
                                 updatedItem = item;
                                 break;
                             }
                         }
                         
                         if (updatedItem)
                         {
                             self.item = [CineplexLibraryItem updateFromServerDatabase:self.item fromDatabaseItem:updatedItem];
                             [self.episodesTableView reloadData];
                         }
                         
                         [[NSNotificationCenter defaultCenter] postNotificationName:CineplexLibraryDidUpdateNotification object:nil userInfo:@{ @"items": items }];
                         
                         // TODO: maybe optimize
                         CineplexFile *updatedFile = nil;
                         for (CineplexLibraryItem *item in items)
                         {
                             for (CineplexFile *candidate in item.files)
                             {
                                 if (candidate.fileID == file.fileID)
                                 {
                                     updatedFile = candidate;
                                     self.item = item;
                                     break;
                                 }
                             }
                             
                             if (updatedFile) { break; }
                         }
                         
                         [self playFile: updatedFile];
                     }];
                 }];
             });
         });
     }];
}

- (void)downloadButtonTapped:(UIButton *)sender
{
    uint64_t fileID = sender.tag;
    
    self.currentDownload = nil;
    
    for (CineplexFile *candidate in self.item.files)
    {
        if (candidate.fileID == fileID)
        {
            self.currentDownload = candidate;
            break;
        }
    }
    
    if (!self.currentDownload) { return; } // not sure what to do about that...
    
    // TODO: maybe not the best way to determine button state, works for now
    if (sender.tintColor == UIColor.systemRedColor) // delete
    {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        NSArray *urls = [fileManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask];
        NSURL *documentsDirectoryURL = [urls firstObject];
        
        NSString *extension = self.currentDownload.path.pathExtension.lowercaseString;
        NSString *filename = [UIUtils sanitizeFilename:self.currentDownload.title];

        // if the title doesn't already have an extension, append the one from the download
        if (filename.pathExtension.length == 0 && extension.length > 0)
        {
            filename = [filename stringByAppendingPathExtension:extension];
        }

        NSURL *destinationURL = [documentsDirectoryURL URLByAppendingPathComponent:filename];

        // remove existing file if it exists at the destination
        if ([fileManager fileExistsAtPath:destinationURL.path])
        {
            [fileManager removeItemAtURL:destinationURL error:nil];
        }

        self.currentDownload.downloadAvailable = false;
//        [self updateIndexFile:self.item.libraryIndex];
        [self updateIndexFile];
        [self.episodesTableView reloadData];
        return;

    }
    
    if ([CineplexAPIClient sharedClient].downloadingFile) { return; }
    
    NSURL *url = [[CineplexAPIClient sharedClient] getItemStreamURL:self.currentDownload];
    if (!url)
    {
        [self showErrorDialog:@"Download failed" withMessage:@"Failed to get download URL"];
        return;
    }
    
    self.statusContainer.hidden = NO;
    self.statusContainer.alpha = 1.0;
    self.progressView.progressTintColor = UIColor.systemBlueColor;
    
    [[CineplexAPIClient sharedClient] startDownloadWithURL:url withFileID:fileID
    withProgressCallback:^(NSURLSession *session, NSURLSessionDownloadTask *downloadTask, int64_t bytesWritten, int64_t totalBytesWritten, int64_t totalBytesExpectedToWrite)
    {
        [self downloadProgressCallback:session withDownloadTask:downloadTask bytesWritten:bytesWritten totalBytesWritten:totalBytesWritten totalBytesExpectedToWrite:totalBytesExpectedToWrite];
    }
    withFinishCallback:^(NSURLSession *session, NSURLSessionDownloadTask *downloadTask, NSURL *location) {
        [self downloadFinishCallback:session withDownloadTask:downloadTask withLocation:location];
    }];
}

- (void)downloadProgressCallback:(NSURLSession *)session withDownloadTask:(NSURLSessionDownloadTask *)downloadTask bytesWritten:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite
{
    float progress = (float)totalBytesWritten / (float)totalBytesExpectedToWrite;
    self.progressView.progress = progress;
    self.progressStatusLabel.text = [NSString stringWithFormat:@"Downloading '%@': %.2f%%", [UIUtils sanitizeFilename:self.currentDownload.title], progress * 100.0f];
}

- (void)downloadFinishCallback:(NSURLSession *)session withDownloadTask:(NSURLSessionDownloadTask *)downloadTask withLocation:(NSURL *)location
{
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSArray *urls = [fileManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask];
    NSURL *documentsDirectoryURL = [urls firstObject];
    
    // set suggested filename
    NSString *extension = self.currentDownload.path.pathExtension.lowercaseString;
    NSString *suggestedFilename = [UIUtils sanitizeFilename:self.currentDownload.title];
    
    if (suggestedFilename.pathExtension.length == 0 && extension.length > 0) { suggestedFilename = [suggestedFilename stringByAppendingPathExtension:extension]; }
    
    NSURL *destinationURL = [documentsDirectoryURL URLByAppendingPathComponent:suggestedFilename];
    
    // remove existing file if it already exists at the destination
    if ([fileManager fileExistsAtPath:destinationURL.path])
    {
        [fileManager removeItemAtURL:destinationURL error:nil];
    }
    
    // move the downloaded file from the temporary folder to the app's documents folder
    NSError *moveError = nil;
    BOOL success = [fileManager moveItemAtURL:location toURL:destinationURL error:&moveError];
    
    if (!success)
    {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showErrorDialog:@"Download failed" withMessage:@"Failed to copy download from temporary folder to app folder"];
        });
    }
    
    // prevent retain cycles
    [session finishTasksAndInvalidate];
    
    // show little animation
    self.progressView.progressTintColor = UIColor.systemGreenColor;
    [self.progressView setProgress:1.0 animated:YES];
    self.progressStatusLabel.text = @"Download finished";
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.25 animations:^{
            self.currentDownload = nil;
            if (!self.currentDownload && !self.remuxing) // if a second download is started don't hide the view, same thing if remuxing
            {
                self.statusContainer.alpha = 0;
            }
        } completion:^(BOOL finished) {
            if (self.currentDownload || self.remuxing)
            {
                self.statusContainer.alpha = 1.0;
                self.statusContainer.hidden = NO;
            }
            else
            {
                self.statusContainer.hidden = YES;
            }
        }];
    });
    
    self.currentDownload.downloadAvailable = true;
    [self updateIndexFile];
    [self.episodesTableView reloadData];
}

/*
- (void)updateIndexFile:(NSInteger)itemIndex
{
    NSString *documentsDirectory = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *filePath = [documentsDirectory stringByAppendingPathComponent:@"index.plist"];
    NSMutableDictionary *index = [NSMutableDictionary dictionaryWithContentsOfFile:filePath];
    if (!index || !index[@"items"]) { return; }
    NSMutableArray *items = [index[@"items"] mutableCopy];
    NSMutableDictionary *plistItem = [[NSMutableDictionary alloc] init];
    NSMutableArray *plistFiles = [NSMutableArray array];
    for (CineplexFile *file in self.item.files)
    {
        [plistFiles addObject:@{
            @"fileID": @(file.fileID),
            @"path": file.path,
            @"title": [UIUtils sanitizeFilename:file.title], // it's possible this contains things like "D:/Media/TV/video.mp4" etc
            @"remuxAvailable": @(file.remuxAvailable),
            @"season": @(file.season),
            @"episode": @(file.episode),
            @"downloadAvailable": @(file.downloadAvailable)
        }];
    }
    
    plistItem[@"itemID"] = @(self.item.itemID);
    plistItem[@"title"] = self.item.title;
    plistItem[@"beginAirDate"] = self.item.beginAirDate;
    plistItem[@"desc"] = self.item.desc;
    plistItem[@"numSeasons"] = @(self.item.numSeasons);
    plistItem[@"files"] = plistFiles;
    plistItem[@"libraryIndex"] = @(self.item.libraryIndex);
    
    items[self.item.libraryIndex] = plistItem;
    index[@"items"] = items;
    if (![index writeToFile:filePath atomically:YES])
    {
        [self showErrorDialog:@"Cache error" withMessage:@"Failed to save indexing file"];
        return;
    }
    
    [self.episodesTableView reloadData];
}
 */
- (void)updateIndexFile
{
    NSString *documentsDirectory = NSSearchPathForDirectoriesInDomains( NSDocumentDirectory, NSUserDomainMask, YES ).firstObject;
    NSString *filePath = [documentsDirectory stringByAppendingPathComponent:@"index.plist"];
    NSMutableDictionary *index = [NSMutableDictionary dictionaryWithContentsOfFile:filePath];

    if (!index || ![index[@"items"] isKindOfClass:[NSArray class]])
    {
        return;
    }

    NSMutableArray *items = [index[@"items"] mutableCopy];

    NSMutableDictionary *plistItem = [NSMutableDictionary dictionary];
    NSMutableArray *plistFiles = [NSMutableArray array];

    for (CineplexFile *file in self.item.files)
    {
        [plistFiles addObject:@{
            @"fileID": @(file.fileID),
            @"path": file.path ?: @"",
            @"title": [UIUtils sanitizeFilename:file.title] ?: @"",
            @"remuxAvailable": @(file.remuxAvailable),
            @"season": @(file.season),
            @"episode": @(file.episode),
            @"downloadAvailable": @(file.downloadAvailable)
        }];
    }

    plistItem[@"itemID"] = @(self.item.itemID);
    plistItem[@"title"] = self.item.title ?: @"";
    plistItem[@"beginAirDate"] = self.item.beginAirDate ?: @"";
    plistItem[@"desc"] = self.item.desc ?: @"";
    plistItem[@"numSeasons"] = @(self.item.numSeasons);
    plistItem[@"files"] = plistFiles;
    plistItem[@"libraryIndex"] = @(self.item.libraryIndex);

    NSInteger existingIndex = NSNotFound;

    for (NSInteger i = 0; i < items.count; i++)
    {
        NSDictionary *existingItem = items[i];

        if ([existingItem[@"itemID"] unsignedLongLongValue] == self.item.itemID)
        {
            existingIndex = i;
            break;
        }
    }

    if (existingIndex != NSNotFound)
    {
        items[existingIndex] = plistItem;
    }
    else
    {
        // The item wasn't in the cache yet
        [items addObject:plistItem];
    }

    index[@"items"] = items;

    if (![index writeToFile:filePath atomically:YES])
    {
        [self showErrorDialog:@"Cache error" withMessage:@"Failed to save indexing file"];
    }
}


- (void)showErrorDialog:(NSString *)title withMessage:(NSString *)msg
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                  message:msg
                                                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Ok"
                                    style:UIAlertActionStyleDefault
                                    handler:nil]];

    [self presentViewController:alert animated:YES completion:nil];
}

- (void)showErrorDialogRoot:(NSString *)title withMessage:(NSString *)msg withOkCompletion:(void (^ __nullable)(UIAlertAction *_Nonnull __strong))completion
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                  message:msg
                                                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Ok"
                                    style:UIAlertActionStyleDefault
                                    handler:completion]];

    // TODO: maybe use a less shitty solution
    UIViewController *rootVC = [UIApplication sharedApplication].keyWindow.rootViewController;
    
    // loop through any to get real root
    while (rootVC.presentedViewController)
    {
        rootVC = rootVC.presentedViewController;
    }
    
    [rootVC presentViewController:alert animated:YES completion:nil];
}

@end
