#import <Foundation/Foundation.h>
#import <HealthKit/HealthKit.h>

@interface StepCounter : NSObject

@property (nonatomic, strong) HKHealthStore *healthStore;

- (void)requestAuthorizationWithCompletion:(void(^)(BOOL success, NSError *error))completion;
- (void)fetchTodayStepCountWithCompletion:(void(^)(double steps, NSError *error))completion;

@end
