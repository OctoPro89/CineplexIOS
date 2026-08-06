//
//  CineplexAPIClient.m
//  Cineplex
//
//  Created by Robert Scoglietti on 8/5/26.
//

#import <Foundation/Foundation.h>
#import "CineplexAPIClient.h"

@implementation CineplexAPIClient

+ (instancetype)sharedClient
{
    static CineplexAPIClient *client;
    static dispatch_once_t onceToken;

    dispatch_once(&onceToken, ^{
        client = [[CineplexAPIClient alloc] init];
//        client.serverURL = @"http://192.168.1.100:45000";
        client.serverURL = @"http://192.168.1.43:45000";
    });

    return client;
}

- (void)pingServer:(CineplexServerPingCompletion)completion
{
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/api/ping", self.serverURL]];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(error || !([json[@"success"] boolValue]) ? YES : NO);
        });
    }];
    
    [task resume];
}

- (void)remuxMedia:(uint64_t)mediaID withCompletionCallback:(CineplexRemuxMediaCompletion)completion
{
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/api/remux?mediaID=%llu", self.serverURL, mediaID]];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(error);
        });
    }];
    
    [task resume];
}

- (void)getServerRemuxStatus:(CineplexServerRemuxStatusCompletion)completion
{
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/api/remux_status", self.serverURL]];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(error || !([json[@"success"] boolValue]) ? YES : NO, [json[@"progress"] floatValue]);
        });
    }];
    
    [task resume];
}

- (void)getServerTmdbStatus:(CineplexServerTmdbStatusCompletion)completion
{
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/api/tmdb_status", self.serverURL]];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(error || !([json[@"success"] boolValue]) ? YES : NO);
        });
    }];
    
    [task resume];
}

- (void)getLibrary:(CineplexItemsCompletion)completion
{
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/api/db/get_items", self.serverURL]];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        if (error)
        {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(nil, error);
            });
            return;
        }

        
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];

        NSMutableArray *items = [NSMutableArray array];

        for (NSDictionary *dict in json[@"items"])
        {
            CineplexLibraryItem *item = [[CineplexLibraryItem alloc] init];

            item.itemID = [dict[@"id"] unsignedLongLongValue];
            item.title = dict[@"title"];

            NSDictionary *meta = dict[@"meta"];

            item.beginAirDate = meta[@"begin_air_date"];
            item.numSeasons = [meta[@"num_seasons"] integerValue];

            NSMutableArray *files = [NSMutableArray array];

            for (NSDictionary *f in dict[@"files"])
            {
                CineplexFile *file = [[CineplexFile alloc] init];

                file.fileID = [f[@"id"] unsignedLongLongValue];
                file.path = f[@"path"];
                file.title = f[@"title"];
                file.season = [f[@"season"] integerValue];
                file.episode = [f[@"episode"] integerValue];

                [files addObject:file];
            }

            item.files = files;

            [items addObject:item];
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            completion(items, nil);
        });

    }];

    [task resume];
}

- (NSURL *)posterURLForItem:(CineplexLibraryItem *)item
{
    NSString *url = [NSString stringWithFormat:@"%@/api/db/get_poster?mediaID=%llu", self.serverURL, item.itemID];
    return [NSURL URLWithString:url];
}

- (void)tmdbPosterURLForItem:(CineplexLibraryItem *)item withCompletionCallback:(CineplexTmdbPosterCompletion)completion
{
    NSString *encodedQuery = [item.title stringByAddingPercentEncodingWithAllowedCharacters: [NSCharacterSet URLQueryAllowedCharacterSet]];
    NSString *urlString = [NSString stringWithFormat:@"%@/api/tmdb_query_poster?query=%@", self.serverURL, encodedQuery];
    
    NSURL *url = [NSURL URLWithString:urlString];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error)
    {
        NSURL *poster = [NSURL URLWithString:[NSString stringWithFormat:@"%@/Checkerboard.png", self.serverURL]];
        
        if (!error && data)
        {
            NSError *jsonError = nil;
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];

            if (!jsonError)
            {
                NSArray *results = json[@"results"];

                if (results.count > 0)
                {
                    NSDictionary *first = results[0];
                    NSString *posterPath = first[@"poster_path"];

                    if (posterPath && ![posterPath isKindOfClass:[NSNull class]])
                    {
                        poster = [NSURL URLWithString:[NSString stringWithFormat: @"https://image.tmdb.org/t/p/w500%@", posterPath]];
                    }
                }
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            completion(poster);
        });
    }];

    [task resume];
}

- (NSURL *)getItemStreamURL:(CineplexFile *)file
{
    NSString *url = [NSString stringWithFormat:@"%@/api/stream_item?mediaID=%llu", self.serverURL, file.fileID];
    return [NSURL URLWithString:url];
}

@end
