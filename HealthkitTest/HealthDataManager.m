#import "HealthDataManager.h"

@implementation HealthDataManager

+ (instancetype)sharedManager {
    static HealthDataManager *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
        sharedInstance.healthStore = [[HKHealthStore alloc] init];
    });
    return sharedInstance;
}

- (BOOL)isHealthDataAvailable {
    return [HKHealthStore isHealthDataAvailable];
}

- (void)requestAuthorizationWithCompletion:(AuthorizationCompletion)completion {
    if (![self isHealthDataAvailable]) {
        NSError *error = [NSError errorWithDomain:@"HealthDataError"
                                             code:-1
                                         userInfo:@{NSLocalizedDescriptionKey: @"设备不支持HealthKit"}];
        completion(NO, error);
        return;
    }
    
    // 定义需要读取的数据类型：步数和血氧
    HKObjectType *stepType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierStepCount];
    HKObjectType *oxygenType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierOxygenSaturation];
    
    NSSet *readTypes = [NSSet setWithObjects:stepType, oxygenType, nil];
    
    [self.healthStore requestAuthorizationToShareTypes:nil
                                             readTypes:readTypes
                                            completion:^(BOOL success, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(success, error);
        });
    }];
}

- (void)fetchTodayStepCountWithCompletion:(StepCountCompletion)completion {
    HKQuantityType *stepType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierStepCount];
    
    // 获取今天的起始时间（午夜）
    NSDate *now = [NSDate date];
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDateComponents *components = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:now];
    NSDate *startOfDay = [calendar dateFromComponents:components];
    
    // 创建时间范围 predicate
    NSPredicate *predicate = [HKQuery predicateForSamplesWithStartDate:startOfDay endDate:now options:HKQueryOptionNone];
    
    // 排序方式
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:HKSampleSortIdentifierEndDate ascending:NO];
    
    // 创建查询
    HKSampleQuery *query = [[HKSampleQuery alloc] initWithSampleType:stepType
                                                          predicate:predicate
                                                              limit:HKObjectQueryNoLimit
                                                    sortDescriptors:@[sortDescriptor]
                                                     resultsHandler:^(HKSampleQuery *query, NSArray<HKSample *> *results, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(nil, error);
            });
            return;
        }
        
        if (!results || results.count == 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(@0, nil);
            });
            return;
        }
        
        // 计算总步数
        double totalSteps = 0;
        for (HKQuantitySample *sample in results) {
            HKQuantity *quantity = sample.quantity;
            totalSteps += [quantity doubleValueForUnit:[HKUnit countUnit]];
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(@(totalSteps), nil);
        });
    }];
    
    // 执行查询
    [self.healthStore executeQuery:query];
}

- (void)fetchTodayOxygenSaturationWithCompletion:(OxygenSaturationCompletion)completion {
    HKQuantityType *oxygenType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierOxygenSaturation];
    
    // 检查设备是否支持血氧数据
    if (!oxygenType) {
        NSError *error = [NSError errorWithDomain:@"HealthDataError"
                                             code:-2
                                         userInfo:@{NSLocalizedDescriptionKey: @"设备不支持血氧数据"}];
        completion(nil, error);
        return;
    }
    
    // 获取今天的起始时间（午夜）
    NSDate *now = [NSDate date];
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDateComponents *components = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:now];
    NSDate *startOfDay = [calendar dateFromComponents:components];
    
    // 创建时间范围 predicate
    NSPredicate *predicate = [HKQuery predicateForSamplesWithStartDate:startOfDay endDate:now options:HKQueryOptionNone];
    
    // 排序方式
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:HKSampleSortIdentifierEndDate ascending:NO];
    
    // 创建查询
    HKSampleQuery *query = [[HKSampleQuery alloc] initWithSampleType:oxygenType
                                                          predicate:predicate
                                                              limit:HKObjectQueryNoLimit
                                                    sortDescriptors:@[sortDescriptor]
                                                     resultsHandler:^(HKSampleQuery *query, NSArray<HKSample *> *results, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(nil, error);
            });
            return;
        }
        
        NSMutableArray *oxygenDataArray = [NSMutableArray array];
        
        for (HKQuantitySample *sample in results) {
            HKQuantity *quantity = sample.quantity;
            double oxygenLevel = [quantity doubleValueForUnit:[HKUnit percentUnit]];
            
            // 格式化时间
            NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
            formatter.dateFormat = @"HH:mm:ss";
            NSString *timeString = [formatter stringFromDate:sample.endDate];
            
            NSDictionary *oxygenData = @{
                @"level": @(oxygenLevel),
                @"time": timeString
            };
            
            [oxygenDataArray addObject:oxygenData];
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(oxygenDataArray, nil);
        });
    }];
    
    // 执行查询
    [self.healthStore executeQuery:query];
}

@end

