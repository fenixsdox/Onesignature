#include "llama.h"
#include <vector>
#include <string>
#include <iostream>
#include <algorithm>
#include <chrono>
using namespace std;
// Host-only evaluation of independent requests. Shared KV entries only for identical tokens.
int main(int argc,char **argv){
 llama_backend_init();
 auto p=llama_model_default_params();p.n_gpu_layers=0;
 auto m=llama_model_load_from_file(argv[1],p);if(!m)return 1;
 auto v=llama_model_get_vocab(m);
 const int N=16;
 auto h=llama_context_default_params(); h.n_ctx=8192;h.n_batch=4096;h.n_seq_max=N;h.kv_unified=true;h.n_threads=5;h.n_threads_batch=5;
 auto c=llama_init_from_model(m,h);if(!c)return 2;
 auto b=llama_batch_init(4096,0,N);
 string sys,g,line;getline(cin,sys);getline(cin,g);replace(g.begin(),g.end(),'~','\n');
 while(cin.good()){
 vector<vector<int>> in;
 for(int k=0;k<N && getline(cin,line);k++){
  string x="<|im_start|>system\n"+sys+"<|im_end|>\n<|im_start|>user\n"+line+"<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n";
  vector<int> t(380);int n=llama_tokenize(v,x.data(),x.size(),t.data(),380,false,true);if(n<1)return 3;
  t.resize(n);in.push_back(t);
 }
 int n=in.size();if(!n)break;
 int prefix=0;
 while(all_of(in.begin(),in.end(),[&](auto &t){return prefix+1<t.size() && t[prefix]==in[0][prefix];}))prefix++;
 llama_memory_clear(llama_get_memory(c),true);b.n_tokens=0;
 auto add=[&](int tok,int pos,int seq,bool out){
 int i=b.n_tokens++;b.token[i]=tok;b.pos[i]=pos;b.n_seq_id[i]=seq<0?n:1;
 for(int j=0;j<b.n_seq_id[i];j++)b.seq_id[i][j]=seq<0?j:seq;
 b.logits[i]=out;return i;};
 vector<int> idx(n);vector<string> ans(n);vector<llama_sampler*> sam(n);
 for(int j=0;j<prefix;j++)add(in[0][j],j,-1,false);
 for(int k=0;k<n;k++){
 auto s=llama_sampler_chain_init(llama_sampler_chain_default_params());sam[k]=s;
 llama_sampler_chain_add(s,llama_sampler_init_grammar(v,g.c_str(),"root"));
 llama_sampler_chain_add(s,llama_sampler_init_temp(.15f));llama_sampler_chain_add(s,llama_sampler_init_dist(42));
 for(int j=prefix;j<in[k].size();j++)idx[k]=add(in[k][j],j,k,j+1==in[k].size());
 }
 for(int step=0;b.n_tokens && step<128;step++){
 if(llama_decode(c,b))return 4;
 b.n_tokens=0;
 for(int k=0;k<n;k++)if(idx[k]>=0){
 auto t=llama_sampler_sample(sam[k],c,idx[k]);
 if(llama_vocab_is_eog(v,t)){idx[k]=-1;continue;}
 char a[512];int l=llama_token_to_piece(v,t,a,512,0,false);if(l<0)return 5;
 ans[k].append(a,l);idx[k]=add(t,in[k].size()+step,k,true);}
 }
 for(int k=0;k<n;k++){cout<<ans[k]<<endl;llama_sampler_free(sam[k]);}
 }
 llama_batch_free(b);llama_free(c);llama_model_free(m);
}
