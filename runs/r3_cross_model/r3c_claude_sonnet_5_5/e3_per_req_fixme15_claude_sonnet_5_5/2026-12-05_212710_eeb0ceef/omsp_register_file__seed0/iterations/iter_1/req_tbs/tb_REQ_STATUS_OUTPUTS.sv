module tb_REQ_STATUS_OUTPUTS;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw, mclk, puc, reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),
    .alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),
    .inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),.reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  initial mclk = 0;
  always #5 mclk = ~mclk;

  reg [8:0] model;   // expected stored SR bits [8:0]

  task chk(input [8:0] v, input [127:0] n);
    begin
      if (status !== {v[8], v[2], v[1], v[0]}) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status %0s got %b exp %b", n, status, {v[8], v[2], v[1], v[0]});
      if (gie !== v[3]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie %0s", n);
      if (cpuoff !== v[4]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff %0s", n);
      if (oscoff !== v[5]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff %0s", n);
      if (scg1 !== v[7]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 %0s", n);
    end
  endtask

  // Immediate cpuoff: new bit=1 must show at once; new=0 with old=0 must stay 0;
  // old=1,new=0 only checked to be known (clears after clock edge).
  task chk_imm(input [15:0] val, input [127:0] n);
    begin
      if (val[4]) begin
        if (cpuoff !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write val %h (%0s)", val, n);
      end else if (!model[4]) begin
        if (cpuoff !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff spurious immediate val %h (%0s)", val, n);
      end else begin
        if (cpuoff !== 1'b0 && cpuoff !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff unknown val %h (%0s)", val, n);
      end
    end
  endtask

  task wr_sr(input [15:0] val);
    begin
      @(negedge mclk);
      reg_dest_val = val; inst_dest = 16'h0004; reg_dest_wr = 1;
      #1;
      chk_imm(val, "dest_wr");
      @(posedge mclk); #1;
      @(negedge mclk);
      reg_dest_wr = 0; inst_dest = 0;
      model = val[8:0];
      #1;
      chk(model, "after write");
    end
  endtask

  task wr_sr_direct(input [15:0] val);
    begin
      @(negedge mclk);
      reg_dest_val = val; reg_sr_wr = 1;
      #1;
      chk_imm(val, "sr_wr");
      @(posedge mclk); #1;
      @(negedge mclk);
      reg_sr_wr = 0;
      model = val[8:0];
      #1;
      chk(model, "after sr_wr");
    end
  endtask

  integer i;
  reg [15:0] pats [0:9];
  initial begin
    alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; puc = 1; reg_dest_wr = 0; reg_pc_call = 0;
    reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0; inst_dest = 0; inst_src = 0;
    pc = 16'h0100; reg_dest_val = 0; reg_sp_val = 0; model = 0;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk); #1;
    chk(9'h0, "reset");

    pats[0] = 16'h0001; pats[1] = 16'h0002; pats[2] = 16'h0004; pats[3] = 16'h0100;
    pats[4] = 16'h0008; pats[5] = 16'h0010; pats[6] = 16'h0020; pats[7] = 16'h0080;
    pats[8] = 16'h0000; pats[9] = 16'h01BF;
    for (i = 0; i < 10; i = i + 1) wr_sr(pats[i]);

    // each control bit set then cleared
    wr_sr(16'h0000);
    wr_sr(16'h0008); wr_sr(16'h0000);
    wr_sr(16'h0010); wr_sr(16'h0000);
    wr_sr(16'h0020); wr_sr(16'h0000);
    wr_sr(16'h0080); wr_sr(16'h0000);
    wr_sr(16'h0107); wr_sr(16'h0000);
    // cpuoff 1->0 and 0->1 transitions
    wr_sr(16'h0010); wr_sr(16'h0020); wr_sr(16'h0010); wr_sr(16'h0000);

    // write via reg_sr_wr
    wr_sr_direct(16'h00B8);
    wr_sr_direct(16'h0000);
    wr_sr_direct(16'h0010);
    wr_sr_direct(16'h0100);
    wr_sr(16'h0000);

    $display("PASS: [REQ_STATUS_OUTPUTS]");
    $finish;
  end
endmodule
