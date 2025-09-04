//
//  ViewController.m
//  HealthkitTest
//
//  Created by yinyibo on 2025/8/27.
//

#import "ViewController.h"
#import "StepCounter.h"
#import "OxygenSaturationManager.h"
#import <HealthKit/HealthKit.h>

@interface ViewController ()
@property (nonatomic, strong) StepCounter *stepCounter;
@property (nonatomic, strong) OxygenSaturationManager *oxygenSaturationManager;
@property (nonatomic, strong) UITextView *logTextView;
@property (nonatomic, strong) UIButton *fetchDataButton;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    [self setupUI];
    
    self.stepCounter = [[StepCounter alloc] init];
    self.oxygenSaturationManager = [[OxygenSaturationManager alloc] init];
}

#pragma mark - UI Setup

- (void)setupUI {
    // 创建按钮
    self.fetchDataButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.fetchDataButton.frame = CGRectMake(20, 80, self.view.frame.size.width - 40, 50);
    [self.fetchDataButton setTitle:@"获取健康数据" forState:UIControlStateNormal];
    self.fetchDataButton.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightMedium];
    self.fetchDataButton.backgroundColor = [UIColor systemBlueColor];
  [self.fetchDataButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.fetchDataButton.layer.cornerRadius = 8;
    [self.fetchDataButton addTarget:self action:@selector(fetchDataButtonTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.fetchDataButton];
    
    // 创建日志文本视图
    self.logTextView = [[UITextView alloc] initWithFrame:CGRectMake(20, 150, self.view.frame.size.width - 40, self.view.frame.size.height - 170)];
    self.logTextView.font = [UIFont systemFontOfSize:14];
    self.logTextView.backgroundColor = [UIColor systemGray6Color];
    self.logTextView.textColor = UIColor.blackColor;
    self.logTextView.editable = NO;
    self.logTextView.layer.cornerRadius = 8;
    self.logTextView.text = @"日志将显示在这里...\n\n";
    [self.view addSubview:self.logTextView];
    
    // 重定向NSLog输出到文本视图
    [self redirectNSLogToTextView];
}

#pragma mark - Button Action

- (void)fetchDataButtonTapped {
    [self appendLog:@"开始获取健康数据..."];
    [self useStepCounter];
    [self useOxygenSaturationManager];
}

#pragma mark - Step Counter

- (void)useStepCounter {
    // 1. 请求授权
    [self.stepCounter requestAuthorizationWithCompletion:^(BOOL success, NSError *error) {
        if (success) {
            [self appendLog:@"步数授权成功"];
            
            // 2. 授权成功后获取今日步数
            [self.stepCounter fetchTodayStepCountWithCompletion:^(double steps, NSError *error) {
                if (error) {
                    [self appendLog:[NSString stringWithFormat:@"获取步数失败: %@", error.localizedDescription]];
                } else {
                    [self appendLog:[NSString stringWithFormat:@"今日步数: %.0f", steps]];
                }
            }];
          
            
        } else {
            [self appendLog:[NSString stringWithFormat:@"步数授权失败: %@", error.localizedDescription]];
        }
    }];
}

#pragma mark - Oxygen Saturation

- (void)useOxygenSaturationManager {
    // 1. 请求授权
    [self.oxygenSaturationManager requestAuthorizationWithCompletion:^(BOOL success, NSError *error) {
        if (success) {
            [self appendLog:@"血氧数据授权成功，可以获取血氧数据"];
            
            // 2. 获取最近的血氧数据
            [self.oxygenSaturationManager fetchLatestOxygenSaturationWithCompletion:^(double saturation, NSDate *date, NSError *error) {
                if (error) {
                    [self appendLog:[NSString stringWithFormat:@"获取血氧数据失败: %@", error.localizedDescription]];
                } else {
                    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
                    formatter.dateFormat = @"yyyy-MM-dd HH:mm:ss";
                    NSString *dateStr = [formatter stringFromDate:date];
                    [self appendLog:[NSString stringWithFormat:@"最近的血氧饱和度: %.1f%%, 测量时间: %@", saturation, dateStr]];
                }
            }];
            
            // 3. 获取今天的血氧数据
            NSDate *todayStart = [self startOfToday];
            NSDate *now = [NSDate date];
            [self.oxygenSaturationManager fetchOxygenSaturationFromStartDate:todayStart
                                                                    endDate:now
                                                                  completion:^(NSArray<HKQuantitySample *> *samples, NSError *error) {
                if (error) {
                    [self appendLog:[NSString stringWithFormat:@"获取今日血氧数据失败: %@", error.localizedDescription]];
                } else {
                  [self appendLog:[NSString stringWithFormat:@"今日共%lu条血氧数据", (unsigned long)samples.count]];
                    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
                    formatter.dateFormat = @"HH:mm:ss";
                    
                    for (HKQuantitySample *sample in samples) {
                        double sat = [sample.quantity doubleValueForUnit:[HKUnit percentUnit]];
                        NSString *timeStr = [formatter stringFromDate:sample.startDate];
                        [self appendLog:[NSString stringWithFormat:@"时间: %@, 血氧: %.1f%%", timeStr, sat]];
                    }
                }
            }];
        } else {
            [self appendLog:[NSString stringWithFormat:@"血氧授权失败: %@", error.localizedDescription]];
        }
    }];
}

#pragma mark - Helper Methods

- (NSDate *)startOfToday {
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDateComponents *components = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay
                                               fromDate:[NSDate date]];
    return [calendar dateFromComponents:components];
}

- (void)appendLog:(NSString *)log {
    // 确保在主线程更新UI
    dispatch_async(dispatch_get_main_queue(), ^{
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"HH:mm:ss";
        NSString *timeStr = [formatter stringFromDate:[NSDate date]];
        NSString *logWithTime = [NSString stringWithFormat:@"[%@] %@\n", timeStr, log];
        
        self.logTextView.text = [self.logTextView.text stringByAppendingString:logWithTime];
        
        // 滚动到最新内容
        NSRange bottomRange = NSMakeRange(self.logTextView.text.length - 1, 1);
        [self.logTextView scrollRangeToVisible:bottomRange];
    });
}

// 重定向NSLog到TextView
- (void)redirectNSLogToTextView {
    freopen([self getLogFilePath].UTF8String, "a+", stdout);
    freopen([self getLogFilePath].UTF8String, "a+", stderr);
    
    // 监听日志文件变化
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSFileHandle *fileHandle = [NSFileHandle fileHandleForReadingAtPath:[self getLogFilePath]];
        [fileHandle seekToEndOfFile];
        
        while (YES) {
            NSData *data = [fileHandle readDataToEndOfFile];
            if (data.length > 0) {
                NSString *log = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
                [self appendLog:log];
            }
            [NSThread sleepForTimeInterval:0.1];
        }
    });
}

// 获取日志文件路径
- (NSString *)getLogFilePath {
    NSString *documentPath = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *logFilePath = [documentPath stringByAppendingPathComponent:@"app.log"];
    return logFilePath;
}

@end
    
