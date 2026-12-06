module tb_REQ_STACK_POINTER_WRITE;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0;
  reg [15:0] inst_dest=0, inst_src=16'h0002, pc=0, reg_dest_val=0, reg_sp_val=0;
  reg reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;
  reg [15:0] exp;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),
    .status(status),.alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),
    .inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),
    .reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task chk(input [255:0] name);
    begin
      #1;
      if (reg_src !== exp)
        $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %0s: src got %h exp %h", name, reg_src, exp);
    end
  endtask

  task cycle(input sp_wr, input [15:0] spv, input dwr, input [15:0] dv, input incr, input [15:0] e, input [255:0] name);
    begin
      @(negedge mclk);
      reg_sp_wr = sp_wr; reg_sp_val = spv;
      reg_dest_wr = dwr; inst_dest = dwr ? 16'h0002 : 16'h0000; reg_dest_val = dv;
      reg_incr = incr; inst_bw = 0;
      @(posedge mclk);
      exp = e;
      chk(name);
      @(negedge mclk);
      reg_sp_wr = 0; reg_dest_wr = 0; reg_incr = 0; inst_dest = 0;
    end
  endtask

  initial begin
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    // sp write even
    cycle(1, 16'h1234, 0, 16'h0, 0, 16'h1234, "sp_even");
    // odd value masked
    cycle(1, 16'h2565, 0, 16'h0, 0, 16'h2564, "sp_odd");
    cycle(1, 16'hFFFF, 0, 16'h0, 0, 16'hFFFE, "sp_ffff");
    // no write holds
    cycle(0, 16'h7777, 0, 16'h0, 0, 16'hFFFE, "hold");
    // sp write with increment: sp write wins
    cycle(1, 16'h3001, 0, 16'h0, 1, 16'h3000, "sp_over_incr");
    // increment alone
    cycle(0, 16'h0, 0, 16'h0, 1, 16'h3002, "incr_only");
    // dest write priority over sp write
    cycle(1, 16'h4444, 1, 16'h5556, 0, 16'h5556, "dest_over_sp");
    cycle(1, 16'h4444, 1, 16'h5557, 1, 16'h5556, "dest_over_sp_odd_incr");
    // sp write to other dest register unaffected by dest select
    cycle(1, 16'h6668, 0, 16'h0, 1, 16'h6668, "sp_again");
    // reset priority
    @(negedge mclk);
    reg_sp_wr = 1; reg_sp_val = 16'h8888; puc = 1;
    @(posedge mclk); exp = 16'h0000; chk("reset");
    @(negedge mclk); puc = 0; reg_sp_wr = 0;
    $display("PASS: [REQ_STACK_POINTER_WRITE]");
    $finish;
  end
endmodule
