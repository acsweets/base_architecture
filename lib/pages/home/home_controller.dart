import '../../base/base.dart';
import '../../models/user_model.dart';
import '../../services/user_manager.dart';

/// 首页控制器
class HomeController extends BaseController<UserModel> {
  @override
  Future<void> loadData() async {
    setLoading();

    // 先从本地获取用户信息
    final localUser = UserManager.instance.currentUser;
    if (localUser != null) {
      setSuccess(localUser);
    }

    // 再从服务器刷新
    final result = await UserManager.instance.fetchUserInfo();
    if (result.isSuccess) {
      setSuccess(UserManager.instance.currentUser);
    } else if (localUser == null) {
      setError(result.msg);
    }
  }
}
