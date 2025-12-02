// 社区讨论页面
import { Post, PostType, Comment, PostPageResult, PostCreateRequest, ShareDetectionData, ContentOption } from '../../models/CommunityModel';
import { ApiService } from '../../services/ApiService';
import { ApiConfig } from '../../config/ApiConfig';
import { Colors, FontSizes, Spacing, BusinessConstants, PostTypeConfig } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { Toast, ToastType } from '../../components/common/Toast';
import { DateUtils, StringUtils } from '../../utils/CommonUtils';
import { UserManager, User } from '../../models/UserModel';
import geoLocationManager from '@ohos.geoLocationManager';
import { ImageUrlHelper } from '../../utils/ImageUrlHelper';

// 用户信息接口
interface UserInfo {
  id: string;
  nickname: string;
}

@Component
export struct Community {
  @State posts: Post[] = [];
  @State currentFilter: PostType | 'all' = 'all';
  @State isLoading: boolean = false;
  @State isLoadingMore: boolean = false;
  @State hasMoreData: boolean = true;
  @State currentPage: number = 1;
  @State pageSize: number = 20;
  @State searchKeyword: string = '';
  @State orderBy: string = 'latest';
  
  // 发布帖子相关状态
  @State postTitle: string = '';
  @State postContent: string = '';
  @State postType: PostType = PostType.EXPERIENCE;
  @State postTags: string[] = [];
  @State postLocation: string = '';
  @State isAIGenerating: boolean = false;  // AI是否正在生成内容
  
  // 对话框控制器
  private createPostDialogController: CustomDialogController | null = null;
  private postDetailDialogController: CustomDialogController | null = null;
  
  // Toast提示
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;
  
  // 帖子详情相关状态
  @State selectedPost: Post | null = null;
  @State postComments: Comment[] = [];
  @State newComment: string = '';
  @State replyToComment: Comment | null = null;
  @State isLoadingComments: boolean = false;

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  
  // 刷新回调注册函数（从父组件传入）
  registerRefresh?: (callback: () => Promise<void>) => void;
  
  // 打开发布框回调注册函数（从父组件传入）
  onRegisterOpenPublish?: (callback: () => void) => void;
  
  // 分享数据相关
  @StorageLink('shareDetectionData') shareDetectionData: ShareDetectionData | null = null;
  @State postImages: string[] = [];
  @State postDetectionResult: string = '';
  
  // 图片预览相关
  @State showImagePreview: boolean = false;
  @State previewImageUrl: string = '';
  
  // 帖子详情内部图片预览
  @State showDetailImagePreview: boolean = false;
  @State detailPreviewImageUrl: string = '';
  
  // 地区分类相关
  @State currentLocation: string = '定位中...';
  @State isLocationLoading: boolean = true;
  @State showLocationDialog: boolean = false;
  @State selectedProvince: string = '';
  @State selectedCity: string = '';
  @State showLocationDropdown: boolean = false;
  @State dropdownLevel: number = 0; // 0: 关闭, 1: 省份列表, 2: 城市列表

  aboutToAppear() {
    this.loadPosts();
    
    // 自动获取当前位置
    this.getCurrentLocationFromAPI();
    
    // 注册刷新回调
    if (this.registerRefresh) {
      this.registerRefresh(this.refreshData.bind(this));
    }
    
    // 注册打开发布框回调
    if (this.onRegisterOpenPublish) {
      this.onRegisterOpenPublish(this.openPublishDialog.bind(this));
    }
    
    // 检查是否有分享的检测数据
    if (this.shareDetectionData) {
      this.openPublishFromShare();
    }
  }

  // 刷新数据的方法
  private async refreshData(): Promise<void> {
    console.info('[Community] 开始刷新社区数据');
    this.currentPage = 1;
    this.hasMoreData = true;
    await this.loadPosts(true);
    console.info('[Community] 社区数据刷新完成');
  }

  // 获取当前位置（用于地区分类）
  private async getCurrentLocation(): Promise<void> {
    console.info('[Community] 📍 开始获取当前位置用于地区分类...');
    this.isLocationLoading = true;
    this.currentLocation = '定位中...';
    
    try {
      // 检查定位权限
      const isLocationEnabled = await geoLocationManager.isLocationEnabled();
      console.info('[Community] 🔍 系统定位开关:', isLocationEnabled ? '✅ 已开启' : '❌ 未开启');
      
      if (!isLocationEnabled) {
        console.warn('[Community] ⚠️ 系统定位服务未开启，使用默认位置');
        this.currentLocation = '全国';
        this.isLocationLoading = false;
        return;
      }
      
      // 配置GPS定位参数
      const requestInfo: geoLocationManager.LocationRequest = {
        priority: geoLocationManager.LocationRequestPriority.ACCURACY,
        scenario: geoLocationManager.LocationRequestScenario.UNSET,
        timeInterval: 0,
        distanceInterval: 0,
        maxAccuracy: 100
      };
      
      // 设置定位超时（8秒）
      const locationTimeout = setTimeout(() => {
        console.warn('[Community] ⚠️ 地区定位超时，使用默认位置');
        this.currentLocation = '全国';
        this.isLocationLoading = false;
      }, 8000);
      
      // 获取当前位置
      geoLocationManager.getCurrentLocation(requestInfo, async (err, location) => {
        clearTimeout(locationTimeout);
        
        if (err) {
          console.error('[Community] ❌ 地区定位失败:', err.message);
          this.currentLocation = '全国';
          this.isLocationLoading = false;
          return;
        }
        
        console.info('[Community] ✅ 地区定位成功！');
        
        // 调用后端API进行逆地理编码
        try {
          const response = await this.apiService.reverseGeocode(location.latitude, location.longitude);
          
          if (response.success && response.data) {
            this.currentLocation = response.data.toString();
            console.info('[Community] ✅ 地区解析成功:', this.currentLocation);
          } else {
            this.currentLocation = '全国';
            console.warn('[Community] ⚠️ 地区解析失败，使用默认位置');
          }
        } catch (error) {
          console.error('[Community] ❌ 地区解析异常:', JSON.stringify(error));
          this.currentLocation = '全国';
        }
        
        this.isLocationLoading = false;
        
        // 定位成功后重新加载对应地区的帖子
        if (this.currentLocation !== '全国') {
          await this.loadPostsByLocation();
        }
      });
    } catch (error) {
      console.error('[Community] ❌ 地区定位异常:', JSON.stringify(error));
      this.currentLocation = '全国';
      this.isLocationLoading = false;
    }
  }

  // 根据地区加载帖子
  private async loadPostsByLocation(): Promise<void> {
    console.info('[Community] 🌍 根据地区加载帖子:', this.currentLocation);
    this.currentPage = 1;
    this.hasMoreData = true;
    await this.loadPosts(true);
  }

  // 打开发布帖子对话框
  private openPublishDialog(): void {
    console.info('[Community] 📝 打开发布帖子对话框');
    
    // 检查是否有分享的检测数据
    const shareData = AppStorage.get<ShareDetectionData>('shareDetectionData');
    if (shareData && shareData.timestamp) {
      // 有分享数据，调用分享发布流程
      console.info('[Community] 📤 检测到分享数据，打开分享发布框');
      this.shareDetectionData = shareData;
      this.openPublishFromShare();
    } else {
      // 无分享数据，打开空白发布框
      console.info('[Community] 📝 无分享数据，打开空白发布框');
      this.createNewPost();
    }
  }

  // 省市数据
  private getProvinceData(): Record<string, string[]> {
    return {
      '北京市': ['东城区', '西城区', '朝阳区', '丰台区', '石景山区', '海淀区', '门头沟区', '房山区', '通州区', '顺义区', '昌平区', '大兴区', '怀柔区', '平谷区', '密云区', '延庆区'],
      '天津市': ['和平区', '河东区', '河西区', '南开区', '河北区', '红桥区', '东丽区', '西青区', '津南区', '北辰区', '武清区', '宝坻区', '滨海新区', '宁河区', '静海区', '蓟州区'],
      '河北省': ['石家庄市', '唐山市', '秦皇岛市', '邯郸市', '邢台市', '保定市', '张家口市', '承德市', '沧州市', '廊坊市', '衡水市'],
      '山西省': ['太原市', '大同市', '阳泉市', '长治市', '晋城市', '朔州市', '晋中市', '运城市', '忻州市', '临汾市', '吕梁市'],
      '内蒙古自治区': ['呼和浩特市', '包头市', '乌海市', '赤峰市', '通辽市', '鄂尔多斯市', '呼伦贝尔市', '巴彦淖尔市', '乌兰察布市', '兴安盟', '锡林郭勒盟', '阿拉善盟'],
      '辽宁省': ['沈阳市', '大连市', '鞍山市', '抚顺市', '本溪市', '丹东市', '锦州市', '营口市', '阜新市', '辽阳市', '盘锦市', '铁岭市', '朝阳市', '葫芦岛市'],
      '吉林省': ['长春市', '吉林市', '四平市', '辽源市', '通化市', '白山市', '松原市', '白城市', '延边朝鲜族自治州'],
      '黑龙江省': ['哈尔滨市', '齐齐哈尔市', '鸡西市', '鹤岗市', '双鸭山市', '大庆市', '伊春市', '佳木斯市', '七台河市', '牡丹江市', '黑河市', '绥化市', '大兴安岭地区'],
      '上海市': ['黄浦区', '徐汇区', '长宁区', '静安区', '普陀区', '虹口区', '杨浦区', '闵行区', '宝山区', '嘉定区', '浦东新区', '金山区', '松江区', '青浦区', '奉贤区', '崇明区'],
      '江苏省': ['南京市', '无锡市', '徐州市', '常州市', '苏州市', '南通市', '连云港市', '淮安市', '盐城市', '扬州市', '镇江市', '泰州市', '宿迁市'],
      '浙江省': ['杭州市', '宁波市', '温州市', '嘉兴市', '湖州市', '绍兴市', '金华市', '衢州市', '舟山市', '台州市', '丽水市'],
      '安徽省': ['合肥市', '芜湖市', '蚌埠市', '淮南市', '马鞍山市', '淮北市', '铜陵市', '安庆市', '黄山市', '滁州市', '阜阳市', '宿州市', '六安市', '亳州市', '池州市', '宣城市'],
      '福建省': ['福州市', '厦门市', '莆田市', '三明市', '泉州市', '漳州市', '南平市', '龙岩市', '宁德市'],
      '江西省': ['南昌市', '景德镇市', '萍乡市', '九江市', '新余市', '鹰潭市', '赣州市', '吉安市', '宜春市', '抚州市', '上饶市'],
      '山东省': ['济南市', '青岛市', '淄博市', '枣庄市', '东营市', '烟台市', '潍坊市', '济宁市', '泰安市', '威海市', '日照市', '临沂市', '德州市', '聊城市', '滨州市', '菏泽市'],
      '河南省': ['郑州市', '开封市', '洛阳市', '平顶山市', '安阳市', '鹤壁市', '新乡市', '焦作市', '濮阳市', '许昌市', '漯河市', '三门峡市', '南阳市', '商丘市', '信阳市', '周口市', '驻马店市', '济源市'],
      '湖北省': ['武汉市', '黄石市', '十堰市', '宜昌市', '襄阳市', '鄂州市', '荆门市', '孝感市', '荆州市', '黄冈市', '咸宁市', '随州市', '恩施土家族苗族自治州', '仙桃市', '潜江市', '天门市', '神农架林区'],
      '湖南省': ['长沙市', '株洲市', '湘潭市', '衡阳市', '邵阳市', '岳阳市', '常德市', '张家界市', '益阳市', '郴州市', '永州市', '怀化市', '娄底市', '湘西土家族苗族自治州'],
      '广东省': ['广州市', '韶关市', '深圳市', '珠海市', '汕头市', '佛山市', '江门市', '湛江市', '茂名市', '肇庆市', '惠州市', '梅州市', '汕尾市', '河源市', '阳江市', '清远市', '东莞市', '中山市', '潮州市', '揭阳市', '云浮市'],
      '广西壮族自治区': ['南宁市', '柳州市', '桂林市', '梧州市', '北海市', '防城港市', '钦州市', '贵港市', '玉林市', '百色市', '贺州市', '河池市', '来宾市', '崇左市'],
      '海南省': ['海口市', '三亚市', '三沙市', '儋州市', '五指山市', '琼海市', '文昌市', '万宁市', '东方市', '定安县', '屯昌县', '澄迈县', '临高县', '白沙黎族自治县', '昌江黎族自治县', '乐东黎族自治县', '陵水黎族自治县', '保亭黎族苗族自治县', '琼中黎族苗族自治县'],
      '重庆市': ['万州区', '涪陵区', '渝中区', '大渡口区', '江北区', '沙坪坝区', '九龙坡区', '南岸区', '北碚区', '綦江区', '大足区', '渝北区', '巴南区', '黔江区', '长寿区', '江津区', '合川区', '永川区', '南川区', '璧山区', '铜梁区', '潼南区', '荣昌区', '开州区', '梁平区', '武隆区'],
      '四川省': ['成都市', '自贡市', '攀枝花市', '泸州市', '德阳市', '绵阳市', '广元市', '遂宁市', '内江市', '乐山市', '南充市', '眉山市', '宜宾市', '广安市', '达州市', '雅安市', '巴中市', '资阳市', '阿坝藏族羌族自治州', '甘孜藏族自治州', '凉山彝族自治州'],
      '贵州省': ['贵阳市', '六盘水市', '遵义市', '安顺市', '毕节市', '铜仁市', '黔西南布依族苗族自治州', '黔东南苗族侗族自治州', '黔南布依族苗族自治州'],
      '云南省': ['昆明市', '曲靖市', '玉溪市', '保山市', '昭通市', '丽江市', '普洱市', '临沧市', '楚雄彝族自治州', '红河哈尼族彝族自治州', '文山壮族苗族自治州', '西双版纳傣族自治州', '大理白族自治州', '德宏傣族景颇族自治州', '怒江傈僳族自治州', '迪庆藏族自治州'],
      '西藏自治区': ['拉萨市', '日喀则市', '昌都市', '林芝市', '山南市', '那曲市', '阿里地区'],
      '陕西省': ['西安市', '铜川市', '宝鸡市', '咸阳市', '渭南市', '延安市', '汉中市', '榆林市', '安康市', '商洛市'],
      '甘肃省': ['兰州市', '嘉峪关市', '金昌市', '白银市', '天水市', '武威市', '张掖市', '平凉市', '酒泉市', '庆阳市', '定西市', '陇南市', '临夏回族自治州', '甘南藏族自治州'],
      '青海省': ['西宁市', '海东市', '海北藏族自治州', '黄南藏族自治州', '海南藏族自治州', '果洛藏族自治州', '玉树藏族自治州', '海西蒙古族藏族自治州'],
      '宁夏回族自治区': ['银川市', '石嘴山市', '吴忠市', '固原市', '中卫市'],
      '新疆维吾尔自治区': ['乌鲁木齐市', '克拉玛依市', '吐鲁番市', '哈密市', '昌吉回族自治州', '博尔塔拉蒙古自治州', '巴音郭楞蒙古自治州', '阿克苏地区', '克孜勒苏柯尔克孜自治州', '喀什地区', '和田地区', '伊犁哈萨克自治州', '塔城地区', '阿勒泰地区', '石河子市', '阿拉尔市', '图木舒克市', '五家渠市', '北屯市', '铁门关市', '双河市', '可克达拉市', '昆玉市', '胡杨河市']
    };
  }

  // 获取省份列表
  private getProvinceList(): string[] {
    return Object.keys(this.getProvinceData());
  }

  // 获取指定省份的城市列表
  private getCityList(province: string): string[] {
    const provinceData = this.getProvinceData();
    return provinceData[province] || [];
  }

  // 使用新的定位API获取位置
  private async getCurrentLocationFromAPI(): Promise<void> {
    console.info('[Community] 📍 使用新API获取当前位置...');
    this.isLocationLoading = true;
    this.currentLocation = '定位中...';
    
    // 清空手动选择的省市状态，让显示回到定位结果
    this.selectedProvince = '';
    this.selectedCity = '';
    
    try {
      const response = await this.apiService.getCurrentLocation();
      
      if (response.success && response.data) {
        this.currentLocation = response.data;
        console.info('[Community] ✅ API定位成功:', this.currentLocation);
        
        // 解析定位结果到省市选择器（仅用于下拉列表数据，不影响显示）
        this.parseLocationToProvinceCity(this.currentLocation, false);
        
        // 根据定位结果重新加载帖子
        if (this.currentLocation !== '全国') {
          await this.loadPostsByLocation();
        }
      } else {
        console.warn('[Community] ⚠️ API定位失败，使用默认位置');
        this.currentLocation = '全国';
        this.selectedProvince = '';
        this.selectedCity = '';
      }
    } catch (error) {
      console.error('[Community] ❌ API定位异常:', JSON.stringify(error));
      this.currentLocation = '全国';
      this.selectedProvince = '';
      this.selectedCity = '';
    } finally {
      this.isLocationLoading = false;
    }
  }

  // 解析定位地址到省市选择器
  private parseLocationToProvinceCity(location: string, setSelected: boolean = true): void {
    console.info('[Community] 📍 解析定位地址:', location);
    
    const provinceData = this.getProvinceData();
    
    // 遍历所有省份，找到匹配的省份和城市
    const entries = Object.entries(provinceData);
    for (let i = 0; i < entries.length; i++) {
      const province = entries[i][0];
      const cities = entries[i][1];
      let matchedProvince = '';
      let matchedCity = '';
      
      // 特殊处理广西壮族自治区
      if (province === '广西壮族自治区' && location.includes('广西')) {
        matchedProvince = province;
      }
      // 其他省份的匹配逻辑
      else if (location.includes(province.replace('省', '').replace('市', '').replace('自治区', '').replace('壮族', '').replace('维吾尔', '').replace('回族', ''))) {
        matchedProvince = province;
      }
      
      // 如果找到了省份，查找匹配的城市
      if (matchedProvince === province) {
        for (const city of cities) {
          if (location.includes(city.replace('市', '').replace('区', '').replace('县', ''))) {
            matchedCity = city;
            console.info('[Community] ✅ 解析成功 - 省份:', province, '城市:', city);
            break;
          }
        }
        
        // 如果没找到具体城市，设置第一个城市作为默认
        if (!matchedCity && cities.length > 0) {
          matchedCity = cities[0];
          console.info('[Community] ✅ 解析成功 - 省份:', province, '默认城市:', cities[0]);
        }
        
        // 只有在setSelected为true时才设置选择状态
        if (setSelected) {
          this.selectedProvince = matchedProvince;
          this.selectedCity = matchedCity;
        }
        
        return;
      }
    }
    
    console.warn('[Community] ⚠️ 无法解析定位地址，保持原始显示');
  }

  // 获取地区显示文本
  private getLocationDisplayText(): string {
    if (this.isLocationLoading) {
      return '定位中...';
    }
    
    if (this.selectedCity && this.selectedProvince) {
      return `${this.selectedProvince} ${this.selectedCity}`;
    }
    
    if (this.selectedProvince) {
      return `${this.selectedProvince} (选择城市)`;
    }
    
    if (this.currentLocation && this.currentLocation !== '定位中...' && this.currentLocation !== '全国') {
      return this.currentLocation;
    }
    
    return '选择地区';
  }

  // 加载帖子列表
  private async loadPosts(refresh: boolean = false) {
    if (refresh) {
    this.isLoading = true;
      this.currentPage = 1;
    } else {
      this.isLoadingMore = true;
    }

    try {
      const filterType = this.currentFilter === 'all' ? undefined : this.currentFilter;
      const keyword = this.searchKeyword.trim() || undefined;
      
      // 🔥 传递地区参数进行筛选
      const locationFilter = (this.currentLocation === '全国' || this.currentLocation === '定位中...') ? undefined : this.currentLocation;
      
      const response = await this.apiService.getCommunityPosts(
        this.currentPage,
        this.pageSize,
        filterType,
        keyword,
        locationFilter,
        this.orderBy
      );

      if (response.success && response.data) {
        const pageResult = response.data;
        
        console.info('[Community] 📦 API返回数据:', JSON.stringify(pageResult.posts.slice(0, 2)));
        
        if (refresh || this.currentPage === 1) {
          this.posts = pageResult.posts;
        } else {
          this.posts = this.posts.concat(pageResult.posts);
        }
        
        this.hasMoreData = pageResult.hasNext;
        this.currentPage += 1;
        
        console.info('[Community] ✅ 加载帖子成功，当前帖子数:', this.posts.length);
        console.info('[Community] 📊 第一个帖子的评论数:', this.posts.length > 0 ? this.posts[0].comments : 'N/A');
      } else {
        console.error('[Community] ❌ API返回失败:', response.message);
        this.showToastMessage('加载帖子失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] ❌ 加载帖子异常:', error);
      console.error('[Community] ❌ 错误详情:', JSON.stringify(error));
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
      
      // 如果是首次加载失败，显示模拟数据
      if (refresh && this.posts.length === 0) {
        console.warn('[Community] ⚠️ 使用模拟数据作为后备（非真实数据！）');
        this.posts = this.generateMockPosts();
      }
    } finally {
      this.isLoading = false;
      this.isLoadingMore = false;
    }
  }

  // 加载更多帖子
  private async loadMorePosts() {
    if (!this.hasMoreData || this.isLoadingMore) {
      return;
    }
    await this.loadPosts(false);
  }

  // 生成模拟帖子数据
  private generateMockPosts(): Post[] {
    return [
      {
        id: '1',
        authorId: '1',
        authorName: '农民老王',
        authorAvatar: undefined,
        type: PostType.EXPERIENCE,
        title: '水稻病虫害防治的实用经验分享',
        content: '经过多年种植经验，我总结了一些防治病虫害的有效方法。首先是预防为主，定期巡田观察；其次是科学用药，不要盲目加大剂量...',
        images: [],
        tags: ['病虫害防治', '经验分享', '水稻种植'],
        likes: 25,
        comments: 8,
        views: 156,
        isLiked: false,
        isBookmarked: false,
        createTime: '2024-03-20T10:00:00Z',
        location: '湖南省长沙市'
      },
      {
        id: '2',
        authorId: '2',
        authorName: '种植达人小李',
        type: PostType.QUESTION,
        title: '水稻叶片出现黄斑，请大家帮忙看看是什么病害？',
        content: '最近发现我家水稻叶片上出现了一些黄色斑点，不知道是什么病害，有经验的朋友帮忙看看，该怎么治疗？',
        images: [],
        tags: ['求助', '病害诊断'],
        likes: 12,
        comments: 15,
        views: 89,
        isLiked: true,
        isBookmarked: true,
        createTime: '2024-03-19T14:30:00Z',
        location: '江西省南昌市'
      },
      {
        id: '3',
        authorId: '3',
        authorName: '农技专家张三',
        type: PostType.NEWS,
        title: '2024年水稻新品种推荐及种植要点',
        content: '今年推出了几个优质高产的水稻新品种，抗病性强，适应性广。以下是详细的种植技术要点...',
        tags: ['新品种', '种植技术', '农技指导'],
        likes: 45,
        comments: 20,
        views: 234,
        isLiked: false,
        isBookmarked: false,
        createTime: '2024-03-18T09:15:00Z'
      }
    ];
  }

  // 获取帖子类型配置
  private getPostTypeConfig(type: PostType): PostTypeConfig {
    const typeKey = type.toString();
    const config = BusinessConstants.POST_TYPES[typeKey];
    return config || { name: '其他', color: Colors.TEXT_SECONDARY };
  }

  // 获取标签颜色（根据索引返回不同颜色）
  private getTagColor(index: number): string {
    const colors = [
      '#4CAF50', // 绿色
      '#2196F3', // 蓝色
      '#FF9800', // 橙色
      '#9C27B0', // 紫色
      '#F44336', // 红色
      '#00BCD4', // 青色
      '#8BC34A', // 浅绿
      '#FF5722'  // 深橙
    ];
    return colors[index % colors.length];
  }

  // 过滤帖子
  private getFilteredPosts(): Post[] {
    return this.posts; // 现在在API层面已经处理了过滤
  }

  // 点赞帖子
  private async toggleLike(post: Post) {
    try {
      const response = await this.apiService.togglePostLike(post.id);
      if (response.success) {
    post.isLiked = !post.isLiked;
    post.likes += post.isLiked ? 1 : -1;
        console.info('[Community] 点赞状态切换成功');
      } else {
        this.showToastMessage('操作失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 切换点赞状态失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 收藏帖子
  private async toggleBookmark(post: Post) {
    try {
      const response = await this.apiService.togglePostBookmark(post.id);
      if (response.success) {
    post.isBookmarked = !post.isBookmarked;
        this.showToastMessage(post.isBookmarked ? '收藏成功' : '取消收藏', ToastType.SUCCESS);
        console.info('[Community] 收藏状态切换成功');
      } else {
        this.showToastMessage('操作失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 切换收藏状态失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 删除帖子
  private async deletePost(post: Post) {
    console.info('[Community] 🗑️ 准备删除帖子:', post.id);
    
    // 弹出确认对话框
    AlertDialog.show({
      title: '确认删除',
      message: `确定要删除帖子"${post.title}"吗？删除后将无法恢复。`,
      primaryButton: {
        value: '取消',
        action: () => {
          console.info('[Community] 取消删除帖子');
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Colors.ERROR,
        action: async () => {
          console.info('[Community] 确认删除帖子');
          await this.confirmDeletePost(post);
        }
      }
    });
  }

  // 确认删除帖子
  private async confirmDeletePost(post: Post) {
    try {
      const response = await this.apiService.deleteCommunityPost(post.id);
      if (response.success) {
        this.showToastMessage('删除成功', ToastType.SUCCESS);
        // 从列表中移除
        this.posts = this.posts.filter(p => p.id !== post.id);
        console.info('[Community] ✅ 帖子已删除');
      } else {
        this.showToastMessage('删除失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] ❌ 删除帖子失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  /**
   * 从检测分享打开发布框（由MainTabs触发）
   * 🚀 优化：先打开发布框，再异步生成AI内容
   */
  private async openPublishFromShare() {
    console.info('[Community] 🎉 从分享打开发布框');
    
    if (!this.shareDetectionData) {
      console.error('[Community] 无分享数据');
      this.showToastMessage('分享数据已失效，请重新分享', ToastType.ERROR);
      return;
    }
    
    // 清空旧数据
    this.clearPostForm();
    
    // 填充分享数据（图片和检测结果）
    this.postImages = [this.shareDetectionData.imageUrl];
    this.postDetectionResult = this.shareDetectionData.detectionResult;
    
    // 设置AI生成状态和占位内容
    this.isAIGenerating = true;
    this.postTitle = 'AI正在生成标题...';
    this.postContent = 'AI正在智能生成帖子内容，请稍候...\n\n检测到的病虫害：' + 
                        this.shareDetectionData.diseases.join('、');
    
    // 🔥 立即打开发布对话框（显示加载状态）
    this.createPostDialogController = new CustomDialogController({
      builder: () => {
        this.CreatePostDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[Community] 发布对话框被取消');
        this.clearPostForm();
        // 清空分享数据
        AppStorage.setOrCreate('shareDetectionData', null);
      }
    });
    
    this.createPostDialogController.open();
    console.info('[Community] ✅ 发布框已打开，开始AI生成内容...');
    
    // 🤖 异步调用AI生成帖子内容（初次生成，使用AI推荐类型）
    setTimeout(async () => {
      await this.generatePostContentByAI(true);
      this.isAIGenerating = false;
      console.info('[Community] ✅ AI内容生成完成');
    }, 100);  // 短延迟确保UI已渲染
  }
  
  /**
   * AI智能生成帖子标题和内容
   * @param isInitial 是否是初次生成（初次生成使用AI推荐类型，后续生成使用用户选择的类型）
   */
  private async generatePostContentByAI(isInitial: boolean = false) {
    if (!this.shareDetectionData) return;
    
    try {
      const diseases = this.shareDetectionData.diseases;
      const detectionResult = this.shareDetectionData.detectionResult;
      
      // 如果不是初次生成，传递用户选择的类型作为偏好
      const preferredType = isInitial ? undefined : this.postType;
      
      console.info('[Community] 🤖 调用AI生成，初次生成:', isInitial, '用户选择类型:', preferredType);
      
      // 调用后端AI生成接口，传递用户偏好的类型
      const response = await this.apiService.generatePost(diseases, detectionResult, preferredType);
      
      if (response.success && response.data) {
        const aiResult = response.data;
        
        // 只在初次生成时使用AI推荐的类型，后续生成保持用户选择
        if (isInitial) {
          this.postType = aiResult.recommendedType || PostType.EXPERIENCE;
          console.info('[Community] ✅ 使用AI推荐类型:', this.postType);
        } else {
          console.info('[Community] ✅ 保持用户选择类型:', this.postType);
        }
        
        // 设置AI生成的标题
        this.postTitle = aiResult.title || this.getFallbackTitle();
        
        // 使用AI推荐的内容（第一个选项，通常是AI生成的）
        if (aiResult.contentOptions && aiResult.contentOptions.length > 0) {
          // 优先使用"AI推荐"风格的内容
          const aiOption = aiResult.contentOptions.find((opt: ContentOption) => opt.style === 'AI推荐');
          this.postContent = aiOption ? aiOption.content : aiResult.contentOptions[0].content;
          console.info('[Community] ✅ 使用AI生成内容，长度:', this.postContent.length);
        } else {
          this.postContent = this.getFallbackContent();
          console.warn('[Community] ⚠️ AI未返回内容选项，使用备选内容');
        }
        
        // 强制触发UI更新
        this.postContent = this.postContent.trim();
        
        console.info('[Community] ✅ AI生成成功 - 标题:', this.postTitle.substring(0, 20), '内容长度:', this.postContent.length);
      } else {
        console.warn('[Community] ⚠️ AI生成失败，使用备选方案');
        this.useFallbackContent();
      }
    } catch (error) {
      console.error('[Community] ❌ AI生成异常，使用备选方案:', error);
      this.useFallbackContent();
    }
  }
  
  /**
   * 使用备选方案（简单模板）
   */
  private useFallbackContent() {
    if (!this.shareDetectionData) return;
    
    // 默认类型：问题求助
    this.postType = PostType.QUESTION;
    
    // 生成标题
    this.postTitle = this.getFallbackTitle();
    
    // 生成内容
    this.postContent = this.getFallbackContent();
  }
  
  /**
   * 备选标题
   */
  private getFallbackTitle(): string {
    if (!this.shareDetectionData || !this.shareDetectionData.diseases || this.shareDetectionData.diseases.length === 0) {
      return '水稻病虫害检测结果分享';
    }
    
    const mainDisease = this.shareDetectionData.diseases[0].replace(/（疑似）|（确诊）/g, '');
    return `发现水稻${mainDisease}，求助防治方案`;
  }
  
  /**
   * 备选内容
   */
  private getFallbackContent(): string {
    if (!this.shareDetectionData) return '';
    
    const diseases = this.shareDetectionData.diseases;
    const diseaseList = diseases.map((d: string, i: number) => `${i + 1}. ${d}`).join('\n');
    
    return `各位老师好，我的水稻检测出以下病虫害：\n\n${diseaseList}\n\n请问有经验的朋友能指导一下防治方法吗？谢谢！`;
  }
  
  /**
   * 通过GPS获取位置
   * HarmonyOS原生GPS定位 + 后端高德地图逆地理编码
   * @returns Promise<void> 等待定位完成
   */
  private getLocationByGPS(): Promise<void> {
    console.info('[Community] 📍 [步骤1] 开始HarmonyOS原GPS定位...');
    
    return new Promise(async (resolve) => {
      try {
        // 检查定位权限
        const isLocationEnabled = await geoLocationManager.isLocationEnabled();
        console.info('[Community] 🔍 [步骤2] 系统定位开关:', isLocationEnabled ? '✅ 已开启' : '❌ 未开启');
        
        if (!isLocationEnabled) {
          console.warn('[Community] ⚠️ 系统定位服务未开启，跳过定位');
          this.postLocation = '';
          resolve();
          return;
        }
        
        // 配置GPS定位参数（优化配置）
        const requestInfo: geoLocationManager.LocationRequest = {
          priority: geoLocationManager.LocationRequestPriority.ACCURACY, // 高精度优先
          scenario: geoLocationManager.LocationRequestScenario.UNSET,
          timeInterval: 0,    // 单次定位
          distanceInterval: 0, // 单次定位
          maxAccuracy: 100    // 最大精度100米
        };
        
        console.info('[Community] 📍 [步骤3] GPS配置:', JSON.stringify(requestInfo));
        
        // 设置定位超时（10秒）
        const locationTimeout = setTimeout(() => {
          console.warn('[Community] ⚠️ GPS定位超时（10秒），跳过定位');
          this.postLocation = '';
          resolve();
        }, 10000);
        
        // 获取当前位置（HarmonyOS原生API）
        geoLocationManager.getCurrentLocation(requestInfo, async (err, location) => {
          clearTimeout(locationTimeout); // 清除超时定时器
          
          if (err) {
            console.error('[Community] ❌ [步骤4] GPS定位失败');
            console.error('[Community] ❌ 错误代码:', err.code);
            console.error('[Community] ❌ 错误信息:', err.message);
            
            // 定位失败的常见原因提示
            let errorHint = '';
            switch (err.code) {
              case 201:
                errorHint = '权限被拒绝，请在设置中允许定位权限';
                break;
              case 801:
                errorHint = '定位服务不可用，请检查GPS开关';
                break;
              case 802:
                errorHint = '定位超时，请在空旷地方重试';
                break;
              default:
                errorHint = '定位失败，请检查网络和GPS设置';
            }
            console.warn('[Community] ⚠️ 失败原因:', errorHint);
            
            this.postLocation = '';
            resolve(); // 定位失败也要继续发布
            return;
          }
          
          console.info('[Community] ✅ [步骤4] HarmonyOS GPS定位成功！');
          console.info('[Community] 📍 经度:', location.longitude);
          console.info('[Community] 📍 纬度:', location.latitude);
          console.info('[Community] 📍 精度:', location.accuracy, '米');
          console.info('[Community] 📍 时间戳:', new Date(location.timeStamp).toLocaleString());
          
          // 检查定位精度
          if (location.accuracy > 1000) {
            console.warn('[Community] ⚠️ 定位精度较低:', location.accuracy, '米，可能影响地址解析精度');
          }
          
          // 调用后端API进行逆地理编码（坐标转地址）
          try {
            console.info('[Community] 🌐 [步骤5] 开始调用后端高德地图逆地理编码API...');
            console.info('[Community] 🌐 API地址:', `${ApiConfig.getInstance().getBaseUrl()}/api/gps/reverse-geocode`);
            console.info('[Community] 🌐 请求参数: lat=' + location.latitude + ', lng=' + location.longitude);
            
            const response = await this.apiService.reverseGeocode(location.latitude, location.longitude);
            
            console.info('[Community] 🌐 [步骤6] 后端高德API响应:', JSON.stringify(response));
            
            if (response.success && response.data) {
              // 后端返回格式化的地址（省+市）
              this.postLocation = response.data.toString();
              console.info('[Community] ✅ [步骤7] 地址解析成功:', this.postLocation);
            } else {
              // 后端解析失败，使用坐标作为备选
              this.postLocation = `${location.latitude.toFixed(4)},${location.longitude.toFixed(4)}`;
              console.warn('[Community] ⚠️ [步骤7] 后端解析失败，使用坐标:', this.postLocation);
            }
          } catch (error) {
            console.error('[Community] ❌ [步骤6] 后端地理编码异常:', JSON.stringify(error));
            this.postLocation = `${location.latitude.toFixed(4)},${location.longitude.toFixed(4)}`;
            console.warn('[Community] ⚠️ 使用坐标作为备选:', this.postLocation);
          }
          
          console.info('[Community] 🎉 [步骤8] 定位流程完成，最终位置:', this.postLocation);
          resolve(); // 定位完成
        });
      } catch (error) {
        console.error('[Community] ❌ GPS定位异常:', JSON.stringify(error));
        this.postLocation = '';
        resolve(); // 异常也要继续发布
      }
    });
  }

  // 发布新帖子（此方法已废弃，仅通过分享发布）
  private createNewPost() {
    console.info('[Community] 🚀 开始创建新帖子');
    this.clearPostForm();
    
    // 使用CustomDialogController
    this.createPostDialogController = new CustomDialogController({
      builder: () => {
        this.CreatePostDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[Community] 发布对话框被取消');
        this.clearPostForm();
      }
    });
    
    this.createPostDialogController.open();
    console.info('[Community] ✅ 对话框已打开');
  }

  // 清空发布表单
  private clearPostForm() {
    this.postTitle = '';
    this.postContent = '';
    this.postType = PostType.EXPERIENCE;
    this.postTags = [];
    this.postLocation = '';
    this.postImages = [];
    this.postDetectionResult = '';
  }

  // 提交发布帖子
  private async submitPost() {
    if (!this.validatePostForm()) {
      return;
    }

    try {
      console.info('[Community] 📍 开始发布流程：先获取定位...');
      
      // 第一步：获取GPS定位
      this.showToastMessage('正在获取位置信息...', ToastType.INFO);
      await this.getLocationByGPS();
      
      console.info('[Community] 📍 定位完成，位置:', this.postLocation || '(未获取到)');
      
      // 第二步：提交帖子数据
      // 🔥 确保图片URL是原始MinIO URL而不是代理URL
      const originalImages = this.postImages.length > 0 ? 
        this.postImages.map(url => this.apiService.convertToOriginalImageUrl(url) || url) : undefined;
      
      const postData: PostCreateRequest = {
        type: this.postType,
        title: this.postTitle,
        content: this.postContent,
        images: originalImages,
        tags: this.postTags.length > 0 ? this.postTags : undefined,
        location: this.postLocation.trim() || undefined,
        detectionResult: this.postDetectionResult || undefined
      };

      console.info('[Community] 📤 准备发布帖子，数据:', JSON.stringify(postData));
      this.showToastMessage('正在发布帖子...', ToastType.INFO);

      const response = await this.apiService.createCommunityPost(postData);
      if (response.success && response.data) {
        this.showToastMessage('发布成功', ToastType.SUCCESS);
        
        // 关闭对话框
        if (this.createPostDialogController) {
          this.createPostDialogController.close();
        }
        
        // 清空分享数据
        AppStorage.setOrCreate('shareDetectionData', null);
        
        this.clearPostForm();
        
        // 重新加载帖子列表
        await this.refreshData();
        console.info('[Community] 帖子发布成功');
      } else {
        this.showToastMessage('发布失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 发布帖子失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 验证发布表单
  private validatePostForm(): boolean {
    if (!this.postTitle.trim()) {
      this.showToastMessage('请输入帖子标题', ToastType.WARNING);
      return false;
    }
    if (!this.postContent.trim()) {
      this.showToastMessage('请输入帖子内容', ToastType.WARNING);
      return false;
    }
    if (this.postTitle.length > 200) {
      this.showToastMessage('标题长度不能超过200字符', ToastType.WARNING);
      return false;
    }
    if (this.postContent.length > 5000) {
      this.showToastMessage('内容长度不能超过5000字符', ToastType.WARNING);
      return false;
    }
    return true;
  }

  // 切换筛选条件
  private switchFilter(filter: PostType | 'all') {
    if (this.currentFilter !== filter) {
      this.currentFilter = filter;
      this.refreshData();
    }
  }

  // 搜索帖子
  private searchPosts() {
    this.refreshData();
  }

  // 显示Toast消息
  private showToastMessage(message: string, type: ToastType) {
    this.toastMessage = message;
    this.toastType = type;
    this.showToast = true;
    
    // 3秒后自动隐藏
    setTimeout(() => {
      this.showToast = false;
    }, 3000);
  }

  // 打开帖子详情
  private async openPostDetail(post: Post) {
    this.selectedPost = post;
    this.newComment = '';
    this.replyToComment = null;
    
    // 增加浏览量（本地）
    post.views += 1;
    
    // 从后端加载评论
    await this.loadPostComments(post.id);
    
    console.info('[Community] 打开帖子详情:', post.title);
    
    // 使用CustomDialogController
    this.postDetailDialogController = new CustomDialogController({
      builder: () => {
        this.PostDetailDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[Community] 帖子详情对话框被取消');
        this.selectedPost = null;
        this.postComments = [];
        this.newComment = '';
        this.replyToComment = null;
      }
    });
    
    this.postDetailDialogController.open();
    console.info('[Community] ✅ 帖子详情对话框已打开');
  }

  // 从后端加载帖子的评论列表
  private async loadPostComments(postId: string) {
    this.isLoadingComments = true;
    
    try {
      const response = await this.apiService.getPostComments(postId);
      
      if (response.success && response.data) {
        this.postComments = response.data;
        console.info('[Community] 加载评论成功，数量:', this.postComments.length);
      } else {
        console.error('[Community] 加载评论失败:', response.message);
        this.postComments = [];
      }
    } catch (error) {
      console.error('[Community] 加载评论异常:', error);
      this.postComments = [];
    } finally {
      this.isLoadingComments = false;
    }
  }


  // 添加评论
  private async addComment() {
    if (!this.newComment.trim()) {
      this.showToastMessage('请输入评论内容', ToastType.WARNING);
      return;
    }

    if (!this.selectedPost) {
      return;
    }

    try {
      const postIdNum = parseInt(this.selectedPost.id);
      const parentIdNum = this.replyToComment ? parseInt(this.replyToComment.id) : undefined;
      
      const response = await this.apiService.createComment(
        postIdNum,
        this.newComment.trim(),
        parentIdNum
      );

      if (response.success && response.data) {
        // 重新加载评论列表
        await this.loadPostComments(this.selectedPost.id);
        
        // 更新帖子的评论数
        if (this.selectedPost) {
          this.selectedPost.comments += 1;
        }
        
        this.showToastMessage(this.replyToComment ? '回复成功' : '评论成功', ToastType.SUCCESS);
        console.info('[Community] 评论创建成功');
        
        // 清空输入
        this.newComment = '';
        this.replyToComment = null;
      } else {
        this.showToastMessage('评论失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 创建评论失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 删除评论
  private async deleteComment(comment: Comment) {
    if (!this.selectedPost) {
      return;
    }

    const currentUserId = this.getCurrentUserInfo().id;
    if (comment.authorId !== currentUserId) {
      this.showToastMessage('只能删除自己的评论', ToastType.WARNING);
      return;
    }

    try {
      const commentIdNum = parseInt(comment.id);
      const response = await this.apiService.deleteComment(commentIdNum);

      if (response.success) {
        // 重新加载评论列表
        await this.loadPostComments(this.selectedPost.id);
        
        // 更新帖子的评论数
        if (this.selectedPost) {
          // 如果是主评论且有回复，需要减去所有回复数量
          const replyCount = comment.replies ? comment.replies.length : 0;
          this.selectedPost.comments -= (1 + replyCount);
        }
        
        this.showToastMessage('删除成功', ToastType.SUCCESS);
        console.info('[Community] 删除评论成功');
      } else {
        this.showToastMessage('删除失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 删除评论失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 点赞评论
  private async toggleCommentLike(comment: Comment) {
    try {
      const commentIdNum = parseInt(comment.id);
      const response = await this.apiService.toggleCommentLike(commentIdNum);

      if (response.success) {
        // 更新本地状态
        comment.isLiked = !comment.isLiked;
        comment.likes += comment.isLiked ? 1 : -1;
        
        const action = comment.isLiked ? '点赞' : '取消点赞';
        console.info(`[Community] ${action}评论成功`);
      } else {
        this.showToastMessage('操作失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 切换评论点赞失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 回复评论
  private replyToCommentAction(comment: Comment) {
    this.replyToComment = comment;
    const displayName = this.getDisplayUserName(comment.authorId, comment.authorName);
    this.newComment = `@${displayName} `;
    console.info('[Community] 回复评论:', displayName);
  }

  // 获取显示的用户名（如果是当前用户就显示"自己"）
  private getDisplayUserName(authorId: string, authorName: string): string {
    if (this.currentUser && authorId === this.currentUser.id.toString()) {
      return '自己';
    }
    return authorName;
  }

  // 获取当前用户的昵称和ID
  private getCurrentUserInfo(): UserInfo {
    if (this.currentUser) {
      return { 
        id: this.currentUser.id.toString(), 
        nickname: this.currentUser.nickname || this.currentUser.username 
      };
    }
    return { id: '1', nickname: '当前用户' };
  }

  build() {
    Stack() {
    Column() {
      // 顶部标题和地区定位（优化样式）
      Row() {
        Column({ space: 2 }) {
          Text('社区讨论')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .letterSpacing(1)
          
          Text('分享交流 · 共同成长')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_DISABLED)
            .opacity(0.8)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        
        // 🔥 地区选择区域
        Row({ space: 8 }) {
          // 定位图标 - 点击重新定位
          Image($r('app.media.location'))
            .width(16)
            .height(16)
            .fillColor(Colors.PRIMARY)
            .onClick(async () => {
              await this.getCurrentLocationFromAPI();
            })
          
          // 统一地区选择器
          Row({ space: 4 }) {
            Text(this.getLocationDisplayText())
              .fontSize(FontSizes.SMALL)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.selectedCity ? Colors.PRIMARY : Colors.TEXT_SECONDARY)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            
            Text('▼')
              .fontSize(10)
              .fontColor(Colors.TEXT_SECONDARY)
          }
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#F8F9FA')
          .borderRadius(16)
          .border({
            width: 1,
            color: Colors.BORDER
          })
          .onClick(() => {
            if (this.showLocationDropdown) {
              this.showLocationDropdown = false;
              this.dropdownLevel = 0;
            } else {
              this.showLocationDropdown = true;
              this.dropdownLevel = 1; // 显示省份列表
            }
          })
        }
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor('#F8F9FA')
        .borderRadius(20)
        .border({
          width: 1,
          color: Colors.BORDER
        })
      }
      .width('100%')
      .padding({ left: Spacing.LARGE, right: Spacing.LARGE, top: Spacing.MEDIUM, bottom: Spacing.MEDIUM })
      .backgroundColor(Colors.SURFACE)

      // 筛选器（美化样式）
      Scroll() {
        Row({ space: 10 }) {
          // 全部按钮
          Text('全部')
            .fontSize(FontSizes.NORMAL)
            .fontWeight(this.currentFilter === 'all' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.currentFilter === 'all' ? Colors.SURFACE : Colors.TEXT_SECONDARY)
            .backgroundColor(this.currentFilter === 'all' ? Colors.PRIMARY : '#F5F5F5')
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .borderRadius(20)
            .border(this.currentFilter === 'all' ? undefined : {
              width: 1,
              color: Colors.BORDER
            })
            .shadow(this.currentFilter === 'all' ? {
              radius: 6,
              color: Colors.PRIMARY + '40',
              offsetX: 0,
              offsetY: 2
            } : undefined)
            .onClick(() => {
              this.switchFilter('all');
            })
            .animation({
              duration: 200,
              curve: Curve.EaseInOut
            })

          ForEach(Object.keys(BusinessConstants.POST_TYPES), (type: string) => {
            Text(BusinessConstants.POST_TYPES[type].name)
              .fontSize(FontSizes.NORMAL)
              .fontWeight(this.currentFilter === type ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.currentFilter === type ? Colors.SURFACE : Colors.TEXT_SECONDARY)
              .backgroundColor(this.currentFilter === type ? Colors.PRIMARY : '#F5F5F5')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .borderRadius(20)
              .border(this.currentFilter === type ? undefined : {
                width: 1,
                color: Colors.BORDER
              })
              .shadow(this.currentFilter === type ? {
                radius: 6,
                color: Colors.PRIMARY + '40',
                offsetX: 0,
                offsetY: 2
              } : undefined)
              .onClick(() => {
                this.switchFilter(type as PostType);
              })
              .animation({
                duration: 200,
                curve: Curve.EaseInOut
              })
          })
        }
        .padding({ left: Spacing.LARGE, right: Spacing.LARGE })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .backgroundColor(Colors.SURFACE)
      .padding({ top: 8, bottom: 12 })

      // 帖子列表
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Colors.PRIMARY)

          Text('加载中...')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
            .margin({ top: 8 })
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column({ space: 16 }) {
            ForEach(this.getFilteredPosts(), (post: Post) => {
              Column({ space: 14 }) {
                // 帖子头部：作者信息和类型
                Row({ space: 12 }) {
                  // 作者头像（增强样式）
                  Stack() {
                    Image(ImageUrlHelper.convertToAccessibleUrl(post.authorAvatar, '[Community-Avatar]') || $r('app.media.startIcon'))
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .backgroundColor('#F0F0F0')
                    
                    // 头像边框渐变
                    Column()
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .border({
                        width: 2,
                        color: $r('sys.color.ohos_id_color_palette8')
                      })
                  }

                  // 作者信息
                  Column({ space: 4 }) {
                    Row({ space: 8 }) {
                      Text(post.authorName)
                        .fontSize(FontSizes.MEDIUM)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Colors.TEXT_PRIMARY)
                      
                      // 认证徽章（示例）
                      Text('✔️')
                        .fontSize(12)
                        .fontColor('#4CAF50')
                      
                      // 🔒 私密标识（仅自己可见）
                      if (post.isPrivate) {
                        Text('🔒 仅自己可见')
                          .fontSize(11)
                          .fontColor('#FF9800')
                          .fontWeight(FontWeight.Medium)
                          .backgroundColor('#FFF3E0')
                          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                          .borderRadius(10)
                      }

                      Blank()

                      // 美化类型标签
                      Text(this.getPostTypeConfig(post.type).name)
                        .fontSize(FontSizes.SMALL)
                        .fontColor(Colors.SURFACE)
                        .fontWeight(FontWeight.Medium)
                        .backgroundColor(this.getPostTypeConfig(post.type).color)
                        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                        .borderRadius(12)
                        .shadow({
                          radius: 4,
                          color: this.getPostTypeConfig(post.type).color + '40',
                          offsetX: 0,
                          offsetY: 2
                        })
                    }
                    .width('100%')

                    Row({ space: 6 }) {
                      Text('🕒')
                        .fontSize(12)
                      Text(DateUtils.getRelativeTime(post.createTime))
                        .fontSize(FontSizes.SMALL)
                        .fontColor(Colors.TEXT_DISABLED)

                      if (post.location) {
                        Image($r('app.media.location'))
                          .width(12)
                          .height(12)
                          .fillColor(Colors.TEXT_DISABLED)
                        Text(post.location)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(Colors.TEXT_DISABLED)
                      }
                    }
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                }

                // 帖子内容（抖音风格布局：标题 → 图片 → 描述）
                Column({ space: 12 }) {
                  // 标题 - 更突出
                  Text(post.title)
                    .fontSize(FontSizes.LARGE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Colors.TEXT_PRIMARY)
                    .lineHeight(26)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .letterSpacing(0.5)

                  // 🔥 帖子图片（如果有的话）- 抖音风格
                  if (post.images && post.images.length > 0) {
                    Column({ space: 8 }) {
                      // 图片容器
                      Image(ImageUrlHelper.convertToAccessibleUrl(post.images?.[0], '[Community-PostImage]'))
                        .width('100%')
                        .aspectRatio(1.2) // 16:10 比例，类似抖音
                        .objectFit(ImageFit.Cover)
                        .borderRadius(12)
                        .backgroundColor('#F5F5F5')
                        .onClick(() => {
                          // 点击图片放大预览
                          if (post.images && post.images.length > 0) {
                            this.previewImageUrl = ImageUrlHelper.convertToAccessibleUrl(post.images[0], '[Community-Preview]') || '';
                            this.showImagePreview = true;
                            console.info('[Community] 📷 预览帖子图片:', this.previewImageUrl);
                          }
                        })
                        .shadow({
                          radius: 8,
                          color: 'rgba(0,0,0,0.1)',
                          offsetX: 0,
                          offsetY: 2
                        })
                      
                      // 多图指示器（如果有多张图片）
                      if (post.images && post.images.length > 1) {
                        Row({ space: 4 }) {
                          Text(`📷 ${post.images.length} 张图片`)
                            .fontSize(FontSizes.SMALL)
                            .fontColor(Colors.TEXT_DISABLED)
                            .backgroundColor('rgba(0,0,0,0.6)')
                            .fontColor(Color.White)
                            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                            .borderRadius(10)
                        }
                        .width('100%')
                        .justifyContent(FlexAlign.End)
                        .margin({ top: -30 })
                        .padding({ right: 12 })
                      }
                    }
                    .width('100%')
                  }

                  // 内容预览 - 更清晰
                  Text(StringUtils.truncate(post.content, 120))
                    .fontSize(FontSizes.NORMAL)
                    .fontColor(Colors.TEXT_SECONDARY)
                    .lineHeight(22)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .opacity(0.85)
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding({ top: 4, bottom: 4 })

                // 标签（美化样式）
                if (post.tags && post.tags.length > 0) {
                  Scroll() {
                    Row({ space: 8 }) {
                      ForEach(post.tags, (tag: string, index: number) => {
                        Text(`#${tag}`)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(this.getTagColor(index))
                          .fontWeight(FontWeight.Medium)
                          .backgroundColor(this.getTagColor(index) + '15')
                          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                          .borderRadius(8)
                          .border({
                            width: 1,
                            color: this.getTagColor(index) + '30'
                          })
                      })
                    }
                  }
                  .scrollable(ScrollDirection.Horizontal)
                  .scrollBar(BarState.Off)
                }

                // 分割线
                Divider()
                  .color(Colors.BORDER)
                  .strokeWidth(1)
                  .opacity(0.3)
                  .margin({ top: 4, bottom: 4 })

                // 互动按钮（美化样式）
                Row() {
                  // 点赞按钮
                  Row({ space: 6 }) {
                    Text(post.isLiked ? '❤️' : '🤍')
                      .fontSize(18)
                      .animation({
                        duration: 300,
                        curve: Curve.EaseInOut
                      })

                    Text(`${post.likes}`)
                      .fontSize(FontSizes.NORMAL)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(post.isLiked ? '#FF6B6B' : Colors.TEXT_SECONDARY)
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(20)
                  .backgroundColor(post.isLiked ? '#FFE5E5' : 'transparent')
                  .onClick(() => {
                    this.toggleLike(post);
                  })

                  // 评论按钮
                  Row({ space: 6 }) {
                    Text('💬')
                      .fontSize(18)

                    Text(`${post.comments}`)
                      .fontSize(FontSizes.NORMAL)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Colors.TEXT_SECONDARY)
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(20)
                  .margin({ left: 12 })

                  // 浏览量
                  Row({ space: 6 }) {
                    Text('👁️')
                      .fontSize(18)

                    Text(`${post.views}`)
                      .fontSize(FontSizes.NORMAL)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Colors.TEXT_SECONDARY)
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(20)
                  .margin({ left: 12 })

                  Blank()

                  // 收藏按钮
                  Row() {
                    Text(post.isBookmarked ? '⭐' : '☆')
                      .fontSize(22)
                      .fontColor(post.isBookmarked ? '#FFD700' : Colors.TEXT_SECONDARY)
                      .animation({
                        duration: 300,
                        curve: Curve.EaseInOut
                      })
                  }
                  .width(40)
                  .height(40)
                  .borderRadius(20)
                  .backgroundColor(post.isBookmarked ? '#FFF9E6' : 'transparent')
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => {
                    this.toggleBookmark(post);
                  })
                  
                  // 删除按钮（只有作者可见）
                  if (post.authorId === this.getCurrentUserInfo().id) {
                    Image($r('app.media.delete'))
                      .width(24)
                      .height(24)
                      .margin({ left: 8 })
                      .onClick(() => {
                        this.deletePost(post);
                      })
                  }
                }
                .width('100%')
                .padding({ top: 4 })
              }
              .width('100%')
              .padding(18)
              .backgroundColor(Colors.SURFACE)
              .borderRadius(16)
              .shadow({
                radius: 12,
                color: 'rgba(0, 0, 0, 0.08)',
                offsetX: 0,
                offsetY: 4
              })
              .border({
                width: 1,
                color: 'rgba(0, 0, 0, 0.05)'
              })
              .onClick(() => {
                this.openPostDetail(post);
              })
              .animation({
                duration: 200,
                curve: Curve.EaseOut
              })
            })

            // 加载更多
            if (this.hasMoreData && this.posts.length > 0) {
              Column() {
                if (this.isLoadingMore) {
                  Row() {
                    LoadingProgress()
                      .width(20)
                      .height(20)
                      .color(Colors.PRIMARY)
                    
                    Text('加载中...')
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)
                      .margin({ left: 8 })
                  }
                  .padding(Spacing.MEDIUM)
                } else {
                  CustomButton({
                    text: '加载更多',
                    type: ButtonType.OUTLINE,
                    buttonSize: ButtonSize.MEDIUM,
                    onButtonClick: () => {
                      this.loadMorePosts();
                    }
                  })
                  .margin({ top: 8, bottom: 8 })
                }
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
            }

            // 底部间距
            Column()
              .height(20)
          }
          .width('100%')
          .padding(Spacing.MEDIUM)
        }
        .layoutWeight(1)
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
        .onScrollEdge((side: Edge) => {
          if (side === Edge.Bottom && this.hasMoreData && !this.isLoadingMore) {
            this.loadMorePosts();
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)

      // 下拉列表背景遮罩
      if (this.showLocationDropdown) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#00000020')
          .onClick(() => {
            this.showLocationDropdown = false;
            this.dropdownLevel = 0;
          })
          .zIndex(999)
      }

      // 统一下拉列表
      if (this.showLocationDropdown) {
        this.LocationDropdownList()
      }
      
      // Toast提示
      if (this.showToast) {
        Toast({
          message: this.toastMessage,
          type: this.toastType,
          isVisible: this.showToast
        })
        .position({ x: '50%', y: 60 })
        .markAnchor({ x: '50%', y: 0 })
        .zIndex(1000)
      }
      
      // 图片预览弹窗
      if (this.showImagePreview) {
        Stack() {
          this.ImagePreviewDialog()
        }
        .position({ x: 0, y: 0 })
        .width('100%')
        .height('100%')
        .zIndex(2000)
      }
      
      // 地区选择弹窗
      if (this.showLocationDialog) {
        Stack() {
          this.LocationSelectionDialog()
        }
        .position({ x: 0, y: 0 })
        .width('100%')
        .height('100%')
        .zIndex(2100)
      }
    }
  }

  // 创建帖子对话框
  @Builder
  CreatePostDialog() {
    Column({ space: 16 }) {
      // 标题栏：显示AI生成状态
      Row({ space: 8 }) {
        Text('发布帖子')
          .fontSize(FontSizes.LARGE)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.TEXT_PRIMARY)
        
        // AI生成中的提示
        if (this.isAIGenerating) {
          Row({ space: 4 }) {
            LoadingProgress()
              .width(16)
              .height(16)
              .color(Colors.PRIMARY)
            
            Text('AI回复中...')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.PRIMARY)
              .fontWeight(FontWeight.Medium)
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor('#E3F2FD')
          .borderRadius(12)
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      // 图片预览（如果有分享图片）
      if (this.postImages.length > 0) {
        Column({ space: 8 }) {
          Text('检测图片')
            .fontSize(FontSizes.NORMAL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
          
          Image(this.postImages[0])
            .width('100%')
            .height(150)
            .objectFit(ImageFit.Cover)
            .borderRadius(8)
            .onClick(() => {
              this.previewImageUrl = this.postImages[0];
              this.showImagePreview = true;
              console.info('[Community] 📷 打开图片预览:', this.previewImageUrl);
            })
        }
      }

      // 帖子类型选择
      Column({ space: 8 }) {
        Text('帖子类型 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        Scroll() {
          Row({ space: 8 }) {
            ForEach(Object.keys(BusinessConstants.POST_TYPES), (type: string) => {
              Text(BusinessConstants.POST_TYPES[type].name)
                .fontSize(FontSizes.SMALL)
                .fontColor(this.postType === type ? Colors.SURFACE : Colors.TEXT_SECONDARY)
                .backgroundColor(this.postType === type ? Colors.PRIMARY : Colors.BACKGROUND)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .borderRadius(16)
                .onClick(async () => {
                  this.postType = type as PostType;
                  console.info('[Community] 👆 用户选择帖子类型:', this.postType);
                  
                  // 立即清空输入框内容
                  this.postTitle = '';
                  this.postContent = '';
                  console.info('[Community] 🧹 清空输入框内容');
                  
                  // 类型变更时重新调用AI生成
                  if (this.shareDetectionData) {
                    this.showToastMessage('正在根据新类型生成内容...', ToastType.INFO);
                    await this.generatePostContentByAI(false);
                  }
                })
            })
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }

      // 标题输入
      Column({ space: 8 }) {
        Text('标题 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        TextInput({ 
          placeholder: this.isAIGenerating ? 'AI正在生成标题...' : '请输入帖子标题', 
          text: this.postTitle 
        })
          .onChange((value: string) => {
            this.postTitle = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .maxLength(200)
          .enabled(!this.isAIGenerating)  // AI生成中禁用编辑
          .opacity(this.isAIGenerating ? 0.6 : 1)
      }

      // 内容输入
      Column({ space: 8 }) {
        Text('内容 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        TextArea({ 
          placeholder: this.isAIGenerating ? 'AI正在智能生成内容...' : '分享你的经验、问题或想法...', 
          text: this.postContent 
        })
          .onChange((value: string) => {
            this.postContent = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .height(120)
          .maxLength(5000)
          .enabled(!this.isAIGenerating)  // AI生成中禁用编辑
          .opacity(this.isAIGenerating ? 0.6 : 1)
      }

      // 发布地点显示（GPS自动获取，仅显示）
      if (this.postLocation) {
        Row({ space: 8 }) {
          Image($r('app.media.location'))
            .width(16)
            .height(16)
            .fillColor(Colors.TEXT_PRIMARY)
          Text(this.postLocation)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
        }
        .width('100%')
        .padding({ left: 8 })
      }

      // 操作按钮
      Row({ space: 12 }) {
        CustomButton({
          text: '取消',
          type: ButtonType.OUTLINE,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            if (this.createPostDialogController) {
              this.createPostDialogController.close();
            }
            this.clearPostForm();
          }
        })
        .layoutWeight(1)

        CustomButton({
          text: '发布',
          type: ButtonType.PRIMARY,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            this.submitPost();
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(24)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(16)
    .width('90%')
  }

  // 帖子详情对话框
  @Builder
  PostDetailDialog() {
    if (this.selectedPost) {
      Stack() {
        // 主要内容
        Column() {
        // 对话框头部
        Row() {
        Text('帖子详情')
          .fontSize(FontSizes.LARGE)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.TEXT_PRIMARY)
          .layoutWeight(1)

        Text('✕')
          .fontSize(FontSizes.EXTRA_LARGE)
          .fontColor(Colors.TEXT_SECONDARY)
          .onClick(() => {
            if (this.postDetailDialogController) {
              this.postDetailDialogController.close();
            }
          })
      }
      .width('100%')
      .padding({ bottom: 16 })

      Scroll() {
        Column({ space: 16 }) {
          // 帖子内容
          this.PostDetailContent()

          // 评论区
          Column({ space: 8 }) {
            Text(`评论 ${this.postComments.length}`)
              .fontSize(FontSizes.NORMAL)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)

            // 评论输入框
            Row({ space: 8 }) {
              TextInput({ 
                placeholder: this.replyToComment ? `回复 @${this.replyToComment.authorName}` : '说点什么...', 
                text: this.newComment 
              })
                .onChange((value: string) => {
                  this.newComment = value;
                })
                .layoutWeight(1)
                .fontSize(FontSizes.NORMAL)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(Colors.BACKGROUND)
                .borderRadius(16)
                .border({
                  width: 1,
                  color: Colors.BORDER
                })

              Text(this.replyToComment ? '回复' : '发布')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.SURFACE)
                .backgroundColor(Colors.PRIMARY)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .borderRadius(12)
                .onClick(() => {
                  this.addComment();
                })
            }

            // 评论列表
            ForEach(this.postComments, (comment: Comment) => {
              this.CommentItem(comment, false)
            })
          }
        }
      }
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Auto)
        }
        .padding(24)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(16)
        .width('95%')
        .height('90%')
        
        // 🔥 帖子详情内部图片预览
        if (this.showDetailImagePreview) {
          this.DetailImagePreviewOverlay()
        }
      }
      .width('95%')
      .height('90%')
    }
  }

  // 帖子详情内容
  @Builder
  PostDetailContent() {
    if (this.selectedPost) {
      Column({ space: 12 }) {
        // 作者信息
        Row({ space: 12 }) {
          Image(ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.authorAvatar, '[Community-DetailAvatar]') || $r('app.media.startIcon'))
            .width(40)
            .height(40)
            .borderRadius(20)
            .backgroundColor('#F0F0F0')

        Column({ space: 4 }) {
          Text(this.selectedPost.authorName)
            .fontSize(FontSizes.NORMAL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Text(DateUtils.getRelativeTime(this.selectedPost.createTime))
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.getPostTypeConfig(this.selectedPost.type).name)
          .fontSize(FontSizes.SMALL)
          .fontColor(this.getPostTypeConfig(this.selectedPost.type).color)
          .backgroundColor(this.getPostTypeConfig(this.selectedPost.type).color + '20')
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(4)
      }

      // 标题
      Text(this.selectedPost.title)
        .fontSize(FontSizes.LARGE)
        .fontWeight(FontWeight.Bold)
        .fontColor(Colors.TEXT_PRIMARY)
        .width('100%')
        .textAlign(TextAlign.Start)
      
      // 🔒 私密标识（详情页）
      if (this.selectedPost.isPrivate) {
        Row({ space: 6 }) {
          Text('🔒')
            .fontSize(14)
          Text('仅自己可见')
            .fontSize(FontSizes.SMALL)
            .fontColor('#FF9800')
            .fontWeight(FontWeight.Medium)
        }
        .backgroundColor('#FFF3E0')
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .borderRadius(12)
      }

      // 🔥 帖子图片（详情页）
      if (this.selectedPost.images && this.selectedPost.images.length > 0) {
        Column({ space: 8 }) {
          // 图片容器
          Image(ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.images?.[0], '[Community-DetailImage]'))
            .width('100%')
            .aspectRatio(1.2)
            .objectFit(ImageFit.Cover)
            .borderRadius(12)
            .backgroundColor('#F5F5F5')
            .onClick(() => {
              // 点击图片在详情弹窗内部预览
              if (this.selectedPost && this.selectedPost.images && this.selectedPost.images.length > 0) {
                const currentImageUrl = ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.images[0], '[Community-DetailPreview]');
                if (currentImageUrl) {
                  this.detailPreviewImageUrl = currentImageUrl;
                  this.showDetailImagePreview = true;
                  console.info('[Community] 📷 在详情内预览图片:', this.detailPreviewImageUrl);
                }
              }
            })
            .shadow({
              radius: 8,
              color: 'rgba(0,0,0,0.1)',
              offsetX: 0,
              offsetY: 2
            })
          
          // 多图指示器
          if (this.selectedPost.images && this.selectedPost.images.length > 1) {
            Row({ space: 4 }) {
              Text(`📷 ${this.selectedPost.images.length} 张图片`)
                .fontSize(FontSizes.SMALL)
                .fontColor(Color.White)
                .backgroundColor('rgba(0,0,0,0.6)')
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(10)
            }
            .width('100%')
            .justifyContent(FlexAlign.End)
            .margin({ top: -30 })
            .padding({ right: 12 })
          }
        }
        .width('100%')
      }

      // 内容
      Text(this.selectedPost.content)
        .fontSize(FontSizes.NORMAL)
        .fontColor(Colors.TEXT_PRIMARY)
        .lineHeight(22)
        .width('100%')
        .textAlign(TextAlign.Start)

      // 标签
      if (this.selectedPost.tags && this.selectedPost.tags.length > 0) {
        Scroll() {
          Row({ space: 6 }) {
            ForEach(this.selectedPost.tags, (tag: string) => {
              Text(`#${tag}`)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.PRIMARY)
                .backgroundColor(Colors.PRIMARY + '10')
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(4)
            })
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }

      // 互动数据
      Row({ space: 20 }) {
        Row({ space: 4 }) {
          Text(this.selectedPost.isLiked ? '❤️' : '🤍')
            .fontSize(FontSizes.MEDIUM)
            .onClick(() => {
              this.toggleLike(this.selectedPost!);
            })

          Text(`${this.selectedPost.likes}`)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
        }

        Row({ space: 4 }) {
          Text('💬')
            .fontSize(FontSizes.MEDIUM)

          Text(`${this.selectedPost.comments}`)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
        }

        Row({ space: 4 }) {
          Text('👁️')
            .fontSize(FontSizes.MEDIUM)

          Text(`${this.selectedPost.views}`)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
        }

        Blank()

        Text(this.selectedPost.isBookmarked ? '⭐' : '☆')
          .fontSize(FontSizes.MEDIUM)
          .onClick(() => {
            this.toggleBookmark(this.selectedPost!);
          })
      }
      .width('100%')
      }
    }
  }

  // 评论项
  @Builder
  CommentItem(comment: Comment, isReply: boolean) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Image(ImageUrlHelper.convertToAccessibleUrl(comment.authorAvatar, '[Community-CommentAvatar]') || $r('app.media.startIcon'))
          .width(32)
          .height(32)
          .borderRadius(16)
          .backgroundColor('#F0F0F0')

        Column({ space: 2 }) {
          Text(this.getDisplayUserName(comment.authorId, comment.authorName))
            .fontSize(FontSizes.NORMAL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Text(comment.content)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_PRIMARY)
            .lineHeight(20)

          Row({ space: 8 }) {
            Text(DateUtils.getRelativeTime(comment.createTime))
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            Row({ space: 4 }) {
              Text(comment.isLiked ? '❤️' : '🤍')
                .fontSize(FontSizes.NORMAL)
                .onClick(() => {
                  this.toggleCommentLike(comment);
                })

              if (comment.likes > 0) {
                Text(`${comment.likes}`)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
            }

            if (!isReply) {
              Text('回复')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.PRIMARY)
                .onClick(() => {
                  this.replyToCommentAction(comment);
                })
            }

            if (comment.authorId === this.getCurrentUserInfo().id) {
              Text('删除')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.ERROR)
                .onClick(() => {
                  this.deleteComment(comment);
                })
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .alignItems(VerticalAlign.Top)
      .padding({ left: isReply ? 40 : 0 })

      // 回复列表
      if (!isReply && comment.replies && comment.replies.length > 0) {
        Column({ space: 8 }) {
          ForEach(comment.replies, (reply: Comment) => {
            this.CommentItem(reply, true)
          })
        }
        .padding({ left: 40 })
      }
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  // 图片预览弹窗
  @Builder
  ImagePreviewDialog() {
    Stack() {
      // 背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Black)
        .opacity(0.8)
        .onClick(() => {
          this.showImagePreview = false;
          console.info('[Community] 📷 关闭图片预览');
        })

      // 图片内容
      Column() {
        Image(this.previewImageUrl)
          .width('90%')
          .height('80%')
          .objectFit(ImageFit.Contain)
          .borderRadius(8)
          .onClick(() => {
            // 点击图片也关闭预览
            this.showImagePreview = false;
            console.info('[Community] 📷 点击图片关闭预览');
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  // 帖子详情内部图片预览遮罩层
  @Builder
  DetailImagePreviewOverlay() {
    Stack() {
      // 背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Black)
        .opacity(0.9)
        .borderRadius(16)
        .onClick(() => {
          this.showDetailImagePreview = false;
          console.info('[Community] 📷 关闭详情内图片预览');
        })

      // 图片内容
      Column() {
        Image(this.detailPreviewImageUrl)
          .width('85%')
          .height('70%')
          .objectFit(ImageFit.Contain)
          .borderRadius(8)
          .onClick(() => {
            // 点击图片也关闭预览
            this.showDetailImagePreview = false;
            console.info('[Community] 📷 点击详情内图片关闭预览');
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .borderRadius(16)
  }

  // 地区选择弹窗组件
  @Builder
  LocationSelectionDialog() {
    Stack() {
      // 背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Black)
        .opacity(0.5)
        .onClick(() => {
          this.showLocationDialog = false;
        })

      // 弹窗内容
      Column({ space: 16 }) {
        // 标题
        Row() {
          Text('选择地区')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .layoutWeight(1)
          
          Text('✕')
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontColor(Colors.TEXT_SECONDARY)
            .onClick(() => {
              this.showLocationDialog = false;
            })
        }
        .width('100%')
        .padding({ bottom: 8 })
        
        // 当前定位
        Row({ space: 12 }) {
          Image($r('app.media.location'))
            .width(18)
            .height(18)
            .fillColor(Colors.PRIMARY)
          
          Column({ space: 4 }) {
            Text('当前定位')
              .fontSize(FontSizes.MEDIUM)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)
            
            Text(this.isLocationLoading ? '定位中...' : this.currentLocation)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          
          Text('重新定位')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.PRIMARY)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(Colors.PRIMARY + '20')
            .borderRadius(12)
            .onClick(() => {
              this.getCurrentLocation();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#F8F9FA')
        .borderRadius(12)
        
        // 热门地区
        Column({ space: 12 }) {
          Text('热门地区')
            .fontSize(FontSizes.MEDIUM)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
          
          // 地区网格
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(['全国', '湖南省', '江西省', '湖北省', '广东省', '广西省', '河南省', '安徽省', '江苏省'], (location: string) => {
              Text(location)
                .fontSize(FontSizes.SMALL)
                .fontColor(this.currentLocation === location ? Colors.SURFACE : Colors.TEXT_PRIMARY)
                .backgroundColor(this.currentLocation === location ? Colors.PRIMARY : '#F5F5F5')
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .borderRadius(16)
                .border(this.currentLocation === location ? undefined : {
                  width: 1,
                  color: Colors.BORDER
                })
                .margin({ right: 8, bottom: 8 })
                .onClick(async () => {
                  this.currentLocation = location;
                  this.showLocationDialog = false;
                  this.isLocationLoading = false;
                  
                  // 根据选择的地区重新加载帖子
                  await this.loadPostsByLocation();
                  
                  this.showToastMessage('已切换到 ' + location, ToastType.SUCCESS);
                })
            })
          }
          .width('100%')
        }
        .alignItems(HorizontalAlign.Start)
      }
      .padding(24)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(16)
      .width('90%')
      .height('60%')
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
  }

  // 统一地区下拉列表
  @Builder
  LocationDropdownList() {
    Column() {
      // 标题栏
      Row({ space: 8 }) {
        if (this.dropdownLevel === 2) {
          // 城市选择时显示返回按钮
          Text('← 返回')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.PRIMARY)
            .onClick(() => {
              this.dropdownLevel = 1;
            })
        }
        
        Text(this.dropdownLevel === 1 ? '选择省份' : `选择城市 (${this.selectedProvince})`)
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .layoutWeight(1)
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })
      .backgroundColor('#F8F9FA')
      .border({
        width: { bottom: 1 },
        color: Colors.BORDER
      })
      
      // 列表内容
      Scroll() {
        Column({ space: 0 }) {
          if (this.dropdownLevel === 1) {
            // 重新定位选项
            Row({ space: 8 }) {
              Image($r('app.media.location'))
                .width(16)
                .height(16)
                .fillColor(Colors.PRIMARY)
              
              Text('重新定位')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.PRIMARY)
                .fontWeight(FontWeight.Medium)
            }
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .width('100%')
            .backgroundColor('#F0F8FF')
            .border({
              width: { bottom: 2 },
              color: Colors.PRIMARY
            })
            .onClick(async () => {
              this.showLocationDropdown = false;
              this.dropdownLevel = 0;
              
              // 显示定位中状态
              this.isLocationLoading = true;
              this.showToastMessage('正在重新定位...', ToastType.SUCCESS);
              
              // 调用后端定位接口
              await this.getCurrentLocationFromAPI();
              
              console.info('[Community] 🔄 用户手动重新定位完成');
            })
            
            // 分割线
            Divider()
              .color(Colors.BORDER)
              .strokeWidth(1)
              .margin({ top: 4, bottom: 4 })
            
            // 显示省份列表
            ForEach(this.getProvinceList(), (province: string) => {
              Text(province)
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_PRIMARY)
                .padding({ left: 16, right: 16, top: 12, bottom: 12 })
                .width('100%')
                .backgroundColor(Colors.SURFACE)
                .border({
                  width: { bottom: 1 },
                  color: Colors.BORDER
                })
                .onClick(() => {
                  this.selectedProvince = province;
                  this.selectedCity = '';
                  this.dropdownLevel = 2; // 切换到城市选择
                  console.info('[Community] 选择省份:', province);
                })
            })
          } else if (this.dropdownLevel === 2) {
            // 显示城市列表
            ForEach(this.getCityList(this.selectedProvince), (city: string) => {
              Text(city)
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_PRIMARY)
                .padding({ left: 16, right: 16, top: 12, bottom: 12 })
                .width('100%')
                .backgroundColor(Colors.SURFACE)
                .border({
                  width: { bottom: 1 },
                  color: Colors.BORDER
                })
                .onClick(async () => {
                  this.selectedCity = city;
                  this.showLocationDropdown = false;
                  this.dropdownLevel = 0;
                  
                  // 更新当前位置并重新加载帖子
                  this.currentLocation = `${this.selectedProvince}${city}`;
                  await this.loadPostsByLocation();
                  
                  this.showToastMessage(`已切换到 ${this.currentLocation}`, ToastType.SUCCESS);
                  console.info('[Community] 选择城市:', city);
                })
            })
          }
        }
      }
      .height(300)
      .scrollBar(BarState.Auto)
    }
    .backgroundColor(Colors.SURFACE)
    .borderRadius(8)
    .border({
      width: 1,
      color: Colors.BORDER
    })
    .shadow({
      radius: 8,
      color: '#00000020',
      offsetX: 0,
      offsetY: 2
    })
    .position({ x: '60%', y: 120 })
    .width('35%')
    .zIndex(1000)
  }
}




