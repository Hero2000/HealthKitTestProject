#import "OxygenSaturationManager.h"

@implementation OxygenSaturationManager

- (instancetype)init {
    self = [super init];
    if (self) {
        _healthStore = [[HKHealthStore alloc] init];
    }
    return self;
}

// 检查设备是否支持HealthKit
- (BOOL)isHealthDataAvailable {
    return [HKHealthStore isHealthDataAvailable];
}

// 请求授权
- (void)requestAuthorizationWithCompletion:(void (^)(BOOL, NSError *))completion {
    if (![self isHealthDataAvailable]) {
        NSError *error = [NSError errorWithDomain:@"OxygenSaturationManager"
                                             code:100
                                         userInfo:@{NSLocalizedDescriptionKey:@"当前设备不支持HealthKit"}];
        completion(NO, error);
        return;
    }
    
    // 获取血氧数据类型
    HKObjectType *oxygenType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierOxygenSaturation];
    
    if (!oxygenType) {
        NSError *error = [NSError errorWithDomain:@"OxygenSaturationManager"
                                             code:101
                                         userInfo:@{NSLocalizedDescriptionKey:@"血氧数据类型不支持"}];
        completion(NO, error);
        return;
    }
    
    NSSet *readTypes = [NSSet setWithObject:oxygenType];
    
    // 请求读取权限
    [self.healthStore requestAuthorizationToShareTypes:nil
                                             readTypes:readTypes
                                          completion:^(BOOL success, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(success, error);
        });
    }];
}

// 获取最近的血氧数据
- (void)fetchLatestOxygenSaturationWithCompletion:(OxygenSaturationCompletion)completion {
    HKQuantityType *oxygenType = [HKQuantityType quantityTypeForIdentifier:HKQuantityTypeIdentifierOxygenSaturation];
    if (!oxygenType) {
        NSError *error = [NSError errorWithDomain:@"OxygenSaturationManager"
                                             code:101
                                         userInfo:@{NSLocalizedDescriptionKey:@"血氧数据类型不支持"}];
        completion(0, nil, error);
        return;
    }
    
    // 创建查询排序方式（按时间降序，最新的在前）
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:HKSampleSortIdentifierStartDate
                                                                     ascending:NO];
    
    // 创建查询（只获取最近的一条数据）
    HKSampleQuery *query = [[HKSampleQuery alloc] initWithSampleType:oxygenType
                                                           predicate:nil
                                                              limit:1
                                                    sortDescriptors:@[sortDescriptor]
                                                     resultsHandler:^(HKSampleQuery *query, NSArray<__kindof HKSample *> *results, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(0, nil, error);
            });
            return;
        }
        
        if (results.count > 0) {
            HKQuantitySample *sample = (HKQuantitySample *)results[0];
            HKQuantity *quantity = sample.quantity;
            // 血氧单位是百分比
            double saturation = [quantity doubleValueForUnit:[HKUnit percentUnit]];
            
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(saturation, sample.startDate, nil);
            });
        } else {
            NSError *noDataError = [NSError errorWithDomain:@"OxygenSaturationManager"
                                                      code:102
                                                  userInfo:@{NSLocalizedDescriptionKey:@"未找到血氧数据"}];
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(0, nil, noDataError);
            });
        }
    }];
    
    [self.healthStore executeQuery:query];
}

// 获取指定时间范围内的血氧数据
- (void)fetchOxygenSaturationFromStartDate:(NSDate *)startDate
                                  endDate:(NSDate *)endDate
                                completion:(void (^)(NSArray<HKQuantitySample *> *, NSError *))completion {
    HKQuantityType *oxygenType = [HKQuantityType quantityTypeForIdentifier:HKQuantityTypeIdentifierOxygenSaturation];
    if (!oxygenType) {
        NSError *error = [NSError errorWithDomain:@"OxygenSaturationManager"
                                             code:101
                                         userInfo:@{NSLocalizedDescriptionKey:@"血氧数据类型不支持"}];
        completion(nil, error);
        return;
    }
    
    // 创建时间范围 predicate
    NSPredicate *predicate = [HKQuery predicateForSamplesWithStartDate:startDate
                                                              endDate:endDate
                                                             options:HKQueryOptionStrictStartDate];
    
    // 创建排序方式
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:HKSampleSortIdentifierStartDate
                                                                     ascending:YES];
    
    // 创建查询
    HKSampleQuery *query = [[HKSampleQuery alloc] initWithSampleType:oxygenType
                                                           predicate:predicate
                                                              limit:HKObjectQueryNoLimit
                                                    sortDescriptors:@[sortDescriptor]
                                                     resultsHandler:^(HKSampleQuery *query, NSArray<__kindof HKSample *> *results, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion((NSArray<HKQuantitySample *> *)results, error);
        });
    }];
    
    [self.healthStore executeQuery:query];
}

@end

