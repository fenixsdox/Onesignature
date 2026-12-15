#include "llama.h"
#include <atomic>
#include <chrono>
#include <vector>
#include <string>
#include <fstream>
#include <iostream>
using namespace std;
static llama_model *model=nullptr;
static llama_context *ctx=nullptr;
static atomic<bool> stop(false);
static chrono::steady_clock::time_point deadline;
static bool aborting(void*) {return stop || chrono::steady_clock::now()>=deadline;}
static void release_model(){
 if(ctx) llama_free(ctx);
 if(model) llama_model_free(model);
 ctx=nullptr; model=nullptr;
}
static string run(string path,string sys,string user,string grammar,int threads){
 deadline=chrono::steady_clock::now()+chrono::seconds(60);
 if(!model){
  llama_backend_init();
  auto p=llama_model_default_params();p.n_gpu_layers=0;
  model=llama_model_load_from_file(path.c_str(),p);
  if(!model)return "MODEL";
 }
 if(!ctx){
  auto p=llama_context_default_params();
  p.n_ctx=2048;p.n_batch=2048;p.n_threads=threads;p.n_threads_batch=threads;
  p.abort_callback=aborting;
  ctx=llama_init_from_model(model,p);
  if(!ctx)return "RAM";
 }
 llama_memory_clear(llama_get_memory(ctx),true);
 auto vocab=llama_model_get_vocab(model);
 string prompt="<|im_start|>system\n"+sys+"<|im_end|>\n<|im_start|>user\n"+user+"<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n";
 vector<llama_token> ids(1792);
 int n=llama_tokenize(vocab,prompt.data(),prompt.size(),ids.data(),ids.size(),false,true);
 if(n<1)return "LENGTH";
 auto g=llama_sampler_init_grammar(vocab,grammar.c_str(),"root");
 if(!g)return "GRAMMAR";
 auto s=llama_sampler_chain_init(llama_sampler_chain_default_params());
 llama_sampler_chain_add(s,g);
 llama_sampler_chain_add(s,llama_sampler_init_temp(0.1f));
 llama_sampler_chain_add(s,llama_sampler_init_dist(42));
 string out;
 for(int i=0;i<256;i++){
  if(aborting(nullptr)||llama_decode(ctx,llama_batch_get_one(ids.data(),n))){out="STOP";break;}
  auto t=llama_sampler_sample(s,ctx,-1);
  if(llama_vocab_is_eog(vocab,t))break;
  char b[512];int len=llama_token_to_piece(vocab,t,b,sizeof(b),0,false);
  if(len<0){out="TOKEN";break;}
  out.append(b,len);ids[0]=t;n=1;
 }
 llama_sampler_free(s);
 return out;
}
#ifdef __ANDROID__
#include <jni.h>
#define JNI(name) extern "C" JNIEXPORT
JNI(cancel) void JNICALL Java_game_LocalAI_cancel(JNIEnv*,jobject){stop=true;}
JNI(reset) void JNICALL Java_game_LocalAI_reset(JNIEnv*,jobject){stop=false;}
JNI(release) void JNICALL Java_game_LocalAI_release(JNIEnv*,jobject){release_model();}
JNI(infer) jbyteArray JNICALL Java_game_LocalAI_infer(JNIEnv* e,jobject,jbyteArray a,jbyteArray b,jbyteArray c,jbyteArray d){
 auto read=[&](jbyteArray x){string v(e->GetArrayLength(x),0);e->GetByteArrayRegion(x,0,v.size(),(jbyte*)v.data());return v;};
 auto y=run(read(a),read(b),read(c),read(d),4);
 auto r=e->NewByteArray(y.size());e->SetByteArrayRegion(r,0,y.size(),(jbyte*)y.data());return r;
}
#else
string file(string name){ifstream f(name);return string(istreambuf_iterator<char>(f),{});}
int main(int argc,char**argv){
 if(argc!=3 && argc!=5)return 1;
 if(argc==5){if(!freopen(argv[3],"r",stdin)||!freopen(argv[4],"w",stdout))return 2;}
 string line;
 string grammar=file("ai/actions.gbnf");
 while(getline(cin,line)){
 auto start=chrono::steady_clock::now();
 auto pos=line.find('\t');if(pos!=string::npos){grammar=line.substr(pos+1);for(char& c:grammar)if(c=='~')c='\n';line.resize(pos);}
 auto y=run(argv[1],file("ai/SYSTEM_PROMPT.txt"),line,grammar,atoi(argv[2]));
 cout<<chrono::duration<double>(chrono::steady_clock::now()-start).count()<<"\t"<<y<<endl;
 }
 release_model();
}
#endif
