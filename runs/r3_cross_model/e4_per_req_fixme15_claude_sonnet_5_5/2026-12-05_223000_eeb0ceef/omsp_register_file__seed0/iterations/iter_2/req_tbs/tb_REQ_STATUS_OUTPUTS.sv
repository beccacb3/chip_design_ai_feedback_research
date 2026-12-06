module tb_REQ_STATUS_OUTPUTS;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  reg reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),
    .status(status),.alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),
    .inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),
    .reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task chk(input [15:0] v);
    reg [3:0] es;
    begin
      es = {v[8], v[2], v[1], v[0]};
      if (status !== es) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status %h exp %h val %h", status, es, v);
      if (gie !== v[3]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie val %h", v);
      if (cpuoff !== v[4]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff val %h", v);
      if (oscoff !== v[5]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff val %h", v);
      if (scg1 !== v[7]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 val %h", v);
    end
  endtask

  // Write SR via dest path; immediate cpuoff checked only when new bit4 is 1
  task wr(input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h0004; reg_dest_wr = 1; reg_dest_val = v;
      #1;
      if (v[4] && cpuoff !== 1'b1)
        $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write val %h", v);
      @(negedge mclk);
      reg_dest_wr = 0; inst_dest = 0;
      #1 chk(v);
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(negedge mclk);
    puc = 0;
    wr(16'h0000);
    wr(16'h0008); wr(16'h0010); wr(16'h0020); wr(16'h0080);
    wr(16'h0100); wr(16'h0001); wr(16'h0002); wr(16'h0004);
    wr(16'h0000);
    wr(16'h0010);  // immediate set from cleared state
    wr(16'h0000);  // clear
    wr(16'h01BF);
    wr(16'h01B7); wr(16'h01AF); wr(16'h019F); wr(16'h013F);
    wr(16'h00BF); wr(16'h01BE); wr(16'h01BD); wr(16'h01BB);
    wr(16'h0000);
    for (i = 0; i < 64; i = i + 1) wr({7'b0, i[5], 1'b0, i[4:0], 3'b000} ^ {13'b0, i[2:0]});
    // hold: no write keeps values
    wr(16'h01B8);
    @(negedge mclk); @(negedge mclk); #1 chk(16'h01B8);
    $display("PASS: [REQ_STATUS_OUTPUTS]");
    $finish;
  end
endmodule
