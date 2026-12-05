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

  task chk(input [15:0] v, input imm);
    begin
      if (gie !== v[3]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] gie mismatch val=%h",v);
      if (oscoff !== v[5]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch val=%h",v);
      if (scg1 !== v[7]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch val=%h",v);
      if (cpuoff !== v[4]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch val=%h imm=%0d",v,imm);
      if (status !== {v[8],v[2],v[1],v[0]}) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] status mismatch val=%h got %h",v,status);
    end
  endtask

  task wr_sr(input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest=16'h0004; reg_dest_wr=1; reg_dest_val=v; inst_bw=0; alu_stat_wr=0;
      #1;
      // immediate cpuoff check before clock edge
      if (cpuoff !== v[4]) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write mismatch val=%h",v);
      @(posedge mclk); #1;
      chk(v,0);
      @(negedge mclk);
      reg_dest_wr=0; inst_dest=0;
    end
  endtask

  integer i;
  reg [15:0] m;
  reg [15:0] pats [0:5];
  initial begin
    @(negedge mclk); @(negedge mclk);
    puc=0;
    // clear everything
    wr_sr(16'h0000);
    // individual bit set / clear
    wr_sr(16'h0008); wr_sr(16'h0000);
    wr_sr(16'h0010); wr_sr(16'h0000);
    wr_sr(16'h0020); wr_sr(16'h0000);
    wr_sr(16'h0080); wr_sr(16'h0000);
    wr_sr(16'h0001); wr_sr(16'h0002); wr_sr(16'h0004); wr_sr(16'h0100);
    wr_sr(16'h0000);
    // all set then clear one at a time
    wr_sr(16'h01BF);
    wr_sr(16'h01B7); wr_sr(16'h01A7); wr_sr(16'h0127); wr_sr(16'h0027);
    // combined patterns
    pats[0]=16'h0038; pats[1]=16'h0098; pats[2]=16'h00A8; pats[3]=16'h0107; pats[4]=16'h0090; pats[5]=16'h0000;
    for (i=0;i<6;i=i+1) wr_sr(pats[i]);
    // hold: outputs stay without write
    wr_sr(16'h00B8);
    @(negedge mclk); @(negedge mclk);
    chk(16'h00B8,0);
    $display("PASS: [REQ_STATUS_OUTPUTS]");
    $finish;
  end
endmodule
