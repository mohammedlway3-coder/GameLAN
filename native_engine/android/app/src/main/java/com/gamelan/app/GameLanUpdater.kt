package com.gamelan.app
import android.app.Activity
import android.app.PendingIntent
import android.content.*
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import org.json.JSONObject
import java.io.*
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

internal class GameLanUpdater(private val a:Activity,private val status:(String)->Unit){
 fun check(){show("Checking for updates…");Thread{try{
  val m=manifest();val target=m.getLong("versionCode");val installed=packageInfo();val current=if(Build.VERSION.SDK_INT>=28)installed.longVersionCode else installed.versionCode.toLong()
  if(target<=current){show("GameLAN is up to date (build $current).");return@Thread}
  val apkUrl=releaseUrl(m.getString("apkUrl"));val apkHash=hashText(m.getString("sha256"));val apkSize=m.getLong("sizeBytes");require(apkSize in 1..MAX)
  val dir=File(a.filesDir,"updates").apply{mkdirs()};val apk=File(dir,"gamelan-$target.apk");var deltaUsed=false;var deltaFailure:String?=null
  val delta=m.optJSONObject("delta")
  if(delta!=null&&delta.optLong("fromVersionCode",-1)==current)try{
   val base=File(a.applicationInfo.sourceDir);val baseHash=hashText(delta.getString("fromSha256"))
   if(sha(base)==baseHash){require(delta.optLong("toVersionCode",-1)==target&&delta.optString("abi")==Build.SUPPORTED_ABIS.firstOrNull())
    val size=delta.getLong("sizeBytes");require(size in 1 until apkSize)
    show("Downloading small update…");val patch=File(dir,"update.gdlt")
    download(releaseUrl(delta.getString("deltaUrl")),patch,size);require(sha(patch)==hashText(delta.getString("deltaSha256")))
    ApkDeltaPatcher.apply(base,patch,apk);patch.delete();require(sha(apk)==apkHash);deltaUsed=true
   }
  }catch(e:Exception){apk.delete();File(dir,"update.gdlt").delete();deltaFailure=e.message?:e.javaClass.simpleName}
  if(!deltaUsed){show(if(deltaFailure==null)"Downloading full update…" else "Delta unavailable ($deltaFailure). Downloading full app…");download(apkUrl,apk,apkSize);require(sha(apk)==apkHash){"Full APK checksum mismatch"} }
  verifyApk(apk,target);show("Update ready. Opening Android installer…");install(apk)
 }catch(e:Exception){show("Update failed: ${e.message?:e.javaClass.simpleName}")}}.start()}
 private fun manifest():JSONObject{val c=URL(MANIFEST).openConnection() as HttpURLConnection;c.connectTimeout=12000;c.readTimeout=15000;c.instanceFollowRedirects=false
  try{require(c.responseCode in 200..299){"Manifest HTTP ${c.responseCode}"};require(c.url.protocol=="https"&&c.url.host=="raw.githubusercontent.com");val s=c.inputStream.bufferedReader().use{it.readText()};require(s.length<262144);return JSONObject(s)}finally{c.disconnect()}}
 private fun releaseUrl(raw:String):String{val u=Uri.parse(raw);val ok=Regex("^/mohammedlway3-coder/GameLAN/releases/download/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$").matches(u.encodedPath.orEmpty())
  require(u.scheme=="https"&&u.host.equals("github.com",true)&&u.port in listOf(-1,443)&&u.userInfo==null&&u.query==null&&u.fragment==null&&ok){"Untrusted release URL"};return u.toString()}
 private fun download(url:String,file:File,size:Long){require(size in 1..MAX);val part=File(file.parentFile,file.name+".part");part.delete();val c=URL(url).openConnection() as HttpURLConnection;c.connectTimeout=15000;c.readTimeout=30000;c.instanceFollowRedirects=true
  try{require(c.responseCode in 200..299){"Download HTTP ${c.responseCode}"};require(c.url.protocol=="https"&&(c.url.host.equals("github.com",true)||c.url.host.lowercase().endsWith(".githubusercontent.com")))
   c.inputStream.use{i->FileOutputStream(part).use{o->val b=ByteArray(65536);var total=0L;while(true){val n=i.read(b);if(n<0)break;total+=n;require(total<=size);o.write(b,0,n)};o.fd.sync();require(total==size){"Incomplete download"}}}
   file.delete();check(part.renameTo(file))
  }catch(e:Exception){part.delete();throw e}finally{c.disconnect()}}
 @Suppress("DEPRECATION") private fun packageInfo():PackageInfo{val f=if(Build.VERSION.SDK_INT>=28)PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES;return a.packageManager.getPackageInfo(a.packageName,f)}
 @Suppress("DEPRECATION") private fun cert(p:PackageInfo):String{val s=if(Build.VERSION.SDK_INT>=28)p.signingInfo?.apkContentsSigners?.firstOrNull() else p.signatures?.firstOrNull();return s?.toByteArray()?.let{digest(it)}.orEmpty()}
 private fun verifyApk(file:File,version:Long){val f=if(Build.VERSION.SDK_INT>=28)PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
  @Suppress("DEPRECATION") val p=a.packageManager.getPackageArchiveInfo(file.absolutePath,f)?:throw SecurityException("Invalid APK")
  require(p.packageName==a.packageName){"Wrong package"};val v=if(Build.VERSION.SDK_INT>=28)p.longVersionCode else p.versionCode.toLong();require(v==version){"Wrong APK version"}
  require(cert(p).isNotEmpty()&&cert(p)==cert(packageInfo())){"Signing key changed. Install the first stable release manually."}}
 private fun install(file:File){if(Build.VERSION.SDK_INT>=26&&!a.packageManager.canRequestPackageInstalls()){show("Allow GameLAN to install updates, then tap again.");a.runOnUiThread{a.startActivity(Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,Uri.parse("package:${a.packageName}")))};return}
  val pm=a.packageManager.packageInstaller;val id=pm.createSession(android.content.pm.PackageInstaller.SessionParams(android.content.pm.PackageInstaller.SessionParams.MODE_FULL_INSTALL))
  pm.openSession(id).use{s->FileInputStream(file).use{i->s.openWrite("gamelan.apk",0,file.length()).use{o->i.copyTo(o);s.fsync(o)}}
   val intent=Intent(a,GameLanInstallReceiver::class.java).setAction(ACTION);val flags=PendingIntent.FLAG_UPDATE_CURRENT or if(Build.VERSION.SDK_INT>=31)PendingIntent.FLAG_MUTABLE else 0
   s.commit(PendingIntent.getBroadcast(a,id,intent,flags).intentSender)}}
 private fun hashText(s:String):String{require(Regex("^[0-9a-fA-F]{64}$").matches(s));return s.lowercase()}
 private fun sha(f:File):String{val d=MessageDigest.getInstance("SHA-256");FileInputStream(f).use{i->val b=ByteArray(65536);while(true){val n=i.read(b);if(n<0)break;d.update(b,0,n)}};return digest(d.digest())}
 private fun digest(b:ByteArray)=b.joinToString(""){"%02x".format(it.toInt() and 255)}
 private fun show(s:String)=a.runOnUiThread{status(s)}
 companion object{private const val MAX=1500000000L;private const val ACTION="com.gamelan.app.UPDATE_RESULT";private const val MANIFEST="https://raw.githubusercontent.com/mohammedlway3-coder/GameLAN/updates/latest.json"}
}
internal class GameLanInstallReceiver:BroadcastReceiver(){override fun onReceive(c:Context,i:Intent){when(i.getIntExtra(android.content.pm.PackageInstaller.EXTRA_STATUS,android.content.pm.PackageInstaller.STATUS_FAILURE)){
 android.content.pm.PackageInstaller.STATUS_PENDING_USER_ACTION->{@Suppress("DEPRECATION") val confirm=i.getParcelableExtra<Intent>(Intent.EXTRA_INTENT);confirm?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);if(confirm!=null)c.startActivity(confirm)}
 android.content.pm.PackageInstaller.STATUS_SUCCESS->android.widget.Toast.makeText(c,"GameLAN updated.",android.widget.Toast.LENGTH_LONG).show()
 else->android.widget.Toast.makeText(c,"Update install failed.",android.widget.Toast.LENGTH_LONG).show()
}}}