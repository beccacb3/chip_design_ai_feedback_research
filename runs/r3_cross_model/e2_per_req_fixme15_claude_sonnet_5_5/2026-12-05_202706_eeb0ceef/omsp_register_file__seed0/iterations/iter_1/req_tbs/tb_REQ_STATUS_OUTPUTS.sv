module tb_REQ_STATUS_OUTPUTS;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk=~mclk;

  reg [15:0] exp_sr;   // expected SR (known after first write)

  task chk(input [15:0] v);
    begin
      if (gie !== v[3]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] gie mismatch val=%h",v);
      if (oscoff !== v[5]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch val=%h",v);
      if (scg1 !== v[7]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch val=%h",v);
      if (cpuoff !== v[4]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch val=%h",v);
      if (status !== {v[8],v[2],v[1],v[0]}) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] status mismatch val=%h got %h",v,status);
    end
  endtask

  // mode 0: reg_dest_wr with inst_dest[2]; mode 1: reg_sr_wr
  task wr_sr(input [15:0] v, input mode);
    begin
      @(negedge mclk);
      alu_stat_wr=0; inst_bw=0; reg_dest_val=v;
      if (mode) begin reg_sr_wr=1; inst_dest=0; reg_dest_wr=0; end
      else begin reg_sr_wr=0; inst_dest=16'h0004; reg_dest_wr=1; end
      #1;
      // immediate cpuoff: set must show at once; 0->0 must stay 0
      if (v[4] && cpuoff !== 1'b1)
        $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate set mismatch val=%h",v);
      if (!v[4] && !exp_sr[4] && cpuoff !== 1'b0)
        $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate stay-clear mismatch val=%h",v);
      @(posedge mclk); #1;
      exp_sr = v;
      chk(exp_sr);
      @(negedge mclk);
      reg_dest_wr=0; reg_sr_wr=0; inst_dest=0;
    end
  endtask

  integer i, k;
  reg [15:0] pats [0:5];
  initial begin
    exp_sr = 16'h0000;
    @(negedge mclk); @(negedge mclk);
    puc=0;
    for (k=0;k<2;k=k+1) begin
      wr_sr(16'h0000,k);
      wr_sr(16'h0008,k); wr_sr(16'h0000,k);
      wr_sr(16'h0010,k); wr_sr(16'h0000,k);
      wr_sr(16'h0020,k); wr_sr(16'h0000,k);
      wr_sr(16'h0080,k); wr_sr(16'h0000,k);
      wr_sr(16'h0001,k); wr_sr(16'h0002,k); wr_sr(16'h0004,k); wr_sr(16'h0100,k);
      wr_sr(16'h0000,k);
      wr_sr(16'h01BF,k);
      wr_sr(16'h01B7,k); wr_sr(16'h01A7,k); wr_sr(16'h0127,k); wr_sr(16'h0027,k);
      pats[0]=16'h0038; pats[1]=16'h0098; pats[2]=16'h00A8; pats[3]=16'h0107; pats[4]=16'h0090; pats[5]=16'h0000;
      for (i=0;i<6;i=i+1) wr_sr(pats[i],k);
      wr_sr(16'h00B8,k);
      @(negedge mclk); @(negedge mclk);
      chk(exp_sr);
    end
    $display("PASS: [REQ_STATUS_OUTPUTS]");
    $finish;
  end
endmodule
