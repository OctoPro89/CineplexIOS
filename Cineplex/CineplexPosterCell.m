//
//  CineplexPosterCell.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <Foundation/Foundation.h>

#import "CineplexPosterCell.h"
#import "CineplexFile.h"
#import "CineplexLibraryItem.h"
#import "CineplexAPIClient.h"
#import "UIUtils.h"

@interface CineplexPosterCell ()

@property (nonatomic, strong) UIImageView *posterView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic) uint64_t representedItemID;

@end

@implementation CineplexPosterCell

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];

    if (self)
    {
        self.backgroundColor = UIColor.clearColor;

        _posterView = [[UIImageView alloc] init];
        _posterView.translatesAutoresizingMaskIntoConstraints = NO;
        _posterView.contentMode = UIViewContentModeScaleAspectFill;
        _posterView.clipsToBounds = YES;
        _posterView.backgroundColor = [UIColor darkGrayColor];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _titleLabel.textColor = UIColor.whiteColor;
        _titleLabel.font = [UIFont boldSystemFontOfSize:15];
        _titleLabel.numberOfLines = 2;

        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _subtitleLabel.textColor = UIColor.lightGrayColor;
        _subtitleLabel.font = [UIFont systemFontOfSize:12];

        [self.contentView addSubview:_posterView];
        [self.contentView addSubview:_titleLabel];
        [self.contentView addSubview:_subtitleLabel];

        [NSLayoutConstraint activateConstraints:@[
            [_posterView.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
            [_posterView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
            [_posterView.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],

            // 2:3 poster ratio
            [_posterView.heightAnchor constraintEqualToAnchor:_posterView.widthAnchor multiplier:1.5],

            [_titleLabel.topAnchor constraintEqualToAnchor:_posterView.bottomAnchor constant:6],
            [_titleLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
            [_titleLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],

            [_subtitleLabel.topAnchor constraintEqualToAnchor:_titleLabel.bottomAnchor constant:2],
            [_subtitleLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
            [_subtitleLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
            [_subtitleLabel.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor]
        ]];
    }

    return self;
}

- (void)configureWithItem:(CineplexLibraryItem *)item
{
    self.titleLabel.text = item.title;

    if (item.numSeasons > 0)
    {
        self.subtitleLabel.text = [NSString stringWithFormat:@"%ld Season%s • %ld Episodes",
                                   (long)item.numSeasons, item.numSeasons > 1 ? "s" : "",
                                   (long)item.files.count];
    }
    else
    {
        self.subtitleLabel.text = [NSString stringWithFormat:@"Movie • %@", item.beginAirDate];
    }

    self.posterView.image = nil;
    self.representedItemID = item.itemID;

    NSURL *url = [[CineplexAPIClient sharedClient] posterURLForItem:item];

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        if (error) {
            return;
        }

        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;
        NSInteger statusCode = httpResponse.statusCode;

        if (statusCode == 200) {
            UIImage *image = [UIImage imageWithData:data];

            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.representedItemID != item.itemID)
                    return;

                self.posterView.image = image;
            });
        } else if (statusCode == 404) {
            // Try tmdb
            [[CineplexAPIClient sharedClient] tmdbPosterURLForItem:item withCompletionCallback:^(NSURL *posterURL) {
                [UIUtils loadImageFromURL:posterURL completion:^(UIImage *image) {
                    if (image)
                    {
                        self.posterView.image = image;
                    }
                }];
            }];
        } else {
            // Handle other HTTP errors if needed.
        }
    }];

    [task resume];
}

- (void)prepareForReuse
{
    [super prepareForReuse];

    self.posterView.image = nil;
    self.titleLabel.text = nil;
    self.subtitleLabel.text = nil;
}

@end
