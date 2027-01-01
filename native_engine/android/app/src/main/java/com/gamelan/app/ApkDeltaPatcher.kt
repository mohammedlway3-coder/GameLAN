package com.gamelan.app
import java.io.*
import java.security.MessageDigest
import java.util.zip.GZIPInputStream
internal object ApkDeltaPatcher {
 private val MAGIC="GAMEDLT2".toByteArray(Charsets.US_ASCII)
 private const val MAX=1500000000L
 fun apply(baseApk:File,patch:File,output:File){
  require(baseApk.isFile&&baseApk.length() in 1..MAX&&patch.isFile&&patch.length()>8)
  val stage=File(output.parentFile,output.name+".partial");stage.delete()
  try{
   DataInputStream(BufferedInputStream(FileInputStream(patch))).use{h->val m=ByteArray(8);h.readFully(m);if(!m.contentEquals(MAGIC))throw SecurityException("Unsupported GameLAN delta")}
   FileInputStream(patch).use{raw->check(raw.skip(8)==8L);DataInputStream(BufferedInputStream(GZIPInputStream(raw))).use{input->
    val baseLen=input.readLong();val targetLen=input.readLong();val baseHash=ByteArray(32).also{input.readFully(it)};val targetHash=ByteArray(32).also{input.readFully(it)};val count=input.readInt()
    require(baseLen==baseApk.length()&&MessageDigest.isEqual(baseHash,hash(baseApk))){"Delta belongs to another installed build"}
    require(targetLen in 1..MAX&&count in 1..2000000)
    RandomAccessFile(baseApk,"r").use{base->FileOutputStream(stage).use{fo->val out=BufferedOutputStream(fo);val buf=ByteArray(65536);var written=0L
     repeat(count){when(input.readUnsignedByte()){
      0->{val off=input.readLong();val len=input.readInt();require(off>=0&&len>0&&off<=base.length()-len.toLong()&&written+len<=targetLen);base.seek(off);var left=len;while(left>0){val n=base.read(buf,0,minOf(buf.size,left));if(n<0)error("Base APK truncated");out.write(buf,0,n);left-=n};written+=len}
      1->{val len=input.readInt();require(len>0&&written+len<=targetLen);var left=len;while(left>0){val n=minOf(buf.size,left);input.readFully(buf,0,n);out.write(buf,0,n);left-=n};written+=len}
      else->throw SecurityException("Unknown delta operation")
     }}
     require(written==targetLen&&input.read()==-1);out.flush();fo.fd.sync()
    }}
    if(!MessageDigest.isEqual(targetHash,hash(stage)))throw SecurityException("Rebuilt APK hash mismatch")
   }}
   output.delete();check(stage.renameTo(output))
  }catch(e:Throwable){stage.delete();output.delete();throw e}
 }
 private fun hash(f:File):ByteArray{val d=MessageDigest.getInstance("SHA-256");FileInputStream(f).use{i->val b=ByteArray(65536);while(true){val n=i.read(b);if(n<0)break;d.update(b,0,n)}};return d.digest()}
}