#import "ViewController.h"
#import "HealthDataManager.h"

@interface ViewController ()

@property (nonatomic, strong) UITextView *logTextView;
@property (nonatomic, strong) UIButton *fetchButton;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    self.title = @"健康数据";
    
    [self setupUI];
}

- (void)setupUI {
    // 创建日志文本视图
    self.logTextView = [[UITextView alloc] init];
    self.logTextView.translatesAutoresizingMaskIntoConstraints = NO;
    self.logTextView.editable = NO;
    self.logTextView.font = [UIFont systemFontOfSize:14];
    self.logTextView.backgroundColor = [UIColor colorWithWhite:0.95 alpha:1.0];
    [self.view addSubview:self.logTextView];
    
    // 创建获取数据按钮
    self.fetchButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.fetchButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.fetchButton setTitle:@"获取健康数据" forState:UIControlStateNormal];
    self.fetchButton.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    [self.fetchButton addTarget:self action:@selector(fetchHealthDataTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.fetchButton setBackgroundColor:[UIColor systemBlueColor]];
    [self.fetchButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    self.fetchButton.layer.cornerRadius = 8;
    [self.view addSubview:self.fetchButton];
    
    // 布局约束
    [NSLayoutConstraint activateConstraints:@[
        // 日志文本视图约束
        [self.logTextView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
        [self.logTextView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [self.logTextView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        
        // 按钮约束
        [self.fetchButton.topAnchor constraintEqualToAnchor:self.logTextView.bottomAnchor constant:16],
        [self.fetchButton.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:32],
        [self.fetchButton.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-32],
        [self.fetchButton.heightAnchor constraintEqualToConstant:44],
        [self.fetchButton.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-16]
    ]];
}

- (void)fetchHealthDataTapped {
    [self addLog:@"开始获取健康数据..."];
    
    HealthDataManager *manager = [HealthDataManager sharedManager];
    
    // 首先检查HealthKit是否可用
    if (![manager isHealthDataAvailable]) {
        [self addLog:@"错误：设备不支持HealthKit"];
        return;
    }
    
    // 请求授权
    [manager requestAuthorizationWithCompletion:^(BOOL success, NSError *error) {
        if (!success) {
            [self addLog:[NSString stringWithFormat:@"授权失败：%@", error.localizedDescription]];
            return;
        }
        
        [self addLog:@"授权成功，开始获取数据..."];
        
        // 并发获取步数和血氧数据
        dispatch_group_t group = dispatch_group_create();
        
        // 获取步数
        dispatch_group_enter(group);
        [manager fetchTodayStepCountWithCompletion:^(NSNumber *stepCount, NSError *error) {
            if (error) {
                [self addLog:[NSString stringWithFormat:@"获取步数失败：%@", error.localizedDescription]];
            } else {
                [self addLog:[NSString stringWithFormat:@"今日步数：%.0f步", stepCount.doubleValue]];
            }
            dispatch_group_leave(group);
        }];
        
        // 获取血氧数据
        dispatch_group_enter(group);
        [manager fetchTodayOxygenSaturationWithCompletion:^(NSArray *oxygenData, NSError *error) {
            if (error) {
                [self addLog:[NSString stringWithFormat:@"获取血氧数据失败：%@", error.localizedDescription]];
            } else {
                if (oxygenData.count == 0) {
                    [self addLog:@"今日无血氧数据"];
                } else {
                    [self addLog:[NSString stringWithFormat:@"今日血氧数据（共%lu条）：", (unsigned long)oxygenData.count]];
                    for (NSDictionary *data in oxygenData) {
                        [self addLog:[NSString stringWithFormat:@"  %@: %.1f%%", data[@"time"], [data[@"level"] doubleValue]]];
                    }
                }
            }
            dispatch_group_leave(group);
        }];
        
        // 所有数据获取完成
        dispatch_group_notify(group, dispatch_get_main_queue(), ^{
            [self addLog:@"健康数据获取完成"];
        });
    }];
}

- (void)addLog:(NSString *)message {
    // 获取当前时间
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"HH:mm:ss";
    NSString *timeString = [formatter stringFromDate:[NSDate date]];
    
    // 格式化日志信息
    NSString *logMessage = [NSString stringWithFormat:@"[%@] %@\n", timeString, message];
    
    // 添加到文本视图
    self.logTextView.text = [self.logTextView.text stringByAppendingString:logMessage];
    
    // 滚动到最后一行
    NSRange range = NSMakeRange(self.logTextView.text.length - 1, 1);
    [self.logTextView scrollRangeToVisible:range];
}

@end

