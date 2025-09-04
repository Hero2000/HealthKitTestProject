#import <Foundation/Foundation.h>
#import <HealthKit/HealthKit.h>

typedef void(^OxygenSaturationCompletion)(double saturation, NSDate *date, NSError *error);

@interface OxygenSaturationManager : NSObject

@property (nonatomic, strong) HKHealthStore *healthStore;

- (instancetype)init;

// 请求健康数据访问权限
- (void)requestAuthorizationWithCompletion:(void(^)(BOOL success, NSError *error))completion;

// 获取最近的血氧数据
- (void)fetchLatestOxygenSaturationWithCompletion:(OxygenSaturationCompletion)completion;

// 获取指定时间范围内的血氧数据
- (void)fetchOxygenSaturationFromStartDate:(NSDate *)startDate
                                  endDate:(NSDate *)endDate
                                completion:(void(^)(NSArray<HKQuantitySample *> *samples, NSError *error))completion;

@end

