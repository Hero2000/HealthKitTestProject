#import "StepCounter.h"

@implementation StepCounter

- (instancetype)init {
    self = [super init];
    if (self) {
        _healthStore = [[HKHealthStore alloc] init];
    }
    return self;
}

- (void)requestAuthorizationWithCompletion:(void(^)(BOOL success, NSError *error))completion {
    // 检查设备是否支持HealthKit
    if (![HKHealthStore isHealthDataAvailable]) {
        NSError *error = [NSError errorWithDomain:@"StepCounter"
                                             code:100
                                         userInfo:@{NSLocalizedDescriptionKey: @"设备不支持HealthKit"}];
        completion(NO, error);
        return;
    }
    
    // 获取步数类型
    HKObjectType *stepType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierStepCount];
    
    // 请求读取权限

    NSSet *shareTypes = [[NSSet alloc] init];
    NSMutableSet *readTypes = [NSMutableSet set];
    [readTypes addObject:stepType];
  
    [self.healthStore requestAuthorizationToShareTypes:nil
                                             readTypes:readTypes
                                  completion:^(BOOL success, NSError *error) {
        completion(success, error);
    }];
}

- (void)fetchTodayStepCountWithCompletion:(void(^)(double steps, NSError *error))completion {
    // 获取步数类型
    HKObjectType *stepType = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierStepCount];
    if (!stepType) {
        NSError *error = [NSError errorWithDomain:@"StepCounter"
                                             code:101
                                         userInfo:@{NSLocalizedDescriptionKey: @"无法获取步数类型"}];
        completion(0, error);
        return;
    }
    
    // 设置查询时间范围（今天）
    NSDate *now = [NSDate date];
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDateComponents *components = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay
                                               fromDate:now];
    NSDate *startOfDay = [calendar dateFromComponents:components];
    
    NSPredicate *predicate = [HKQuery predicateForSamplesWithStartDate:startOfDay
                                                              endDate:now
                                                             options:HKQueryOptionStrictEndDate];
    
    // 创建排序描述符（按时间排序）
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:HKSampleSortIdentifierStartDate
                                                                   ascending:NO];
    
    // 创建查询
    HKSampleQuery *query = [[HKSampleQuery alloc] initWithSampleType:stepType
                                                           predicate:predicate
                                                               limit:HKObjectQueryNoLimit
                                                     sortDescriptors:@[sortDescriptor]
                                                      resultsHandler:^(HKSampleQuery *query, NSArray<HKSample *> *results, NSError *error) {
        if (error) {
            completion(0, error);
            return;
        }
        
        // 计算总步数
        double totalSteps = 0;
        for (HKQuantitySample *sample in results) {
            HKQuantity *quantity = sample.quantity;
            totalSteps += [quantity doubleValueForUnit:[HKUnit countUnit]];
        }
        
        completion(totalSteps, nil);
    }];
    
    // 执行查询
    [self.healthStore executeQuery:query];
}

@end

