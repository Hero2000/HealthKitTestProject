#import <Foundation/Foundation.h>
#import <HealthKit/HealthKit.h>

typedef void(^StepCountCompletion)(NSNumber *stepCount, NSError *error);
typedef void(^OxygenSaturationCompletion)(NSArray *oxygenData, NSError *error);
typedef void(^AuthorizationCompletion)(BOOL success, NSError *error);

@interface HealthDataManager : NSObject

@property (nonatomic, strong) HKHealthStore *healthStore;

+ (instancetype)sharedManager;

// 检查设备是否支持HealthKit
- (BOOL)isHealthDataAvailable;

// 请求健康数据授权
- (void)requestAuthorizationWithCompletion:(AuthorizationCompletion)completion;

// 获取今日步数
- (void)fetchTodayStepCountWithCompletion:(StepCountCompletion)completion;

// 获取今日血氧数据
- (void)fetchTodayOxygenSaturationWithCompletion:(OxygenSaturationCompletion)completion;

@end

