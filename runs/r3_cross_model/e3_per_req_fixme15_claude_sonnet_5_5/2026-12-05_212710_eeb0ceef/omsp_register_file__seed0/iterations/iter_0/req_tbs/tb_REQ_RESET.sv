module tb_REQ_RESET;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw, mclk, puc, reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1),
    .status(status), .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  initial mclk = 0;
  always #5 mclk = ~mclk;

  integer i;

  task idle;
    begin
      reg_dest_wr = 0; reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0;
      reg_incr = 0; reg_pc_call = 0; alu_stat_wr = 0; alu_stat = 0;
      inst_bw = 0;
    end
  endtask

  task wr(input integer r, input [15:0] v);
    begin
      @(negedge mclk);
      idle;
      inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 1;
      @(negedge mclk);
      idle;
    end
  endtask

  task chk_all(input integer skip0);
    integer k;
    begin
      for (k = 1; k < 16; k = k + 1) begin
        inst_src = 16'h1 << k;
        inst_dest = 16'h1 << k;
        #1;
        if (reg_src !== 16'h0) $fatal(1, "FAIL: [REQ_RESET] reg_src r%0d not zero: %h", k, reg_src);
        if (reg_dest !== 16'h0) $fatal(1, "FAIL: [REQ_RESET] reg_dest r%0d not zero: %h", k, reg_dest);
      end
      if (status !== 4'h0) $fatal(1, "FAIL: [REQ_RESET] status not zero: %h", status);
      if (cpuoff !== 0 || gie !== 0 || oscoff !== 0 || scg1 !== 0)
        $fatal(1, "FAIL: [REQ_RESET] control bits not zero");
    end
  endtask

  task fill;
    integer k;
    begin
      for (k = 1; k < 16; k = k + 1) wr(k, 16'hA5A5 ^ (k * 16'h1111));
      // status/control bits set
      wr(2, 16'h01BF);
    end
  endtask

  task do_puc;
    begin
      @(negedge mclk);
      idle;
      puc = 1;
      @(negedge mclk);
      @(negedge mclk);
      puc = 0;
      @(negedge mclk);
    end
  endtask

  initial begin
    puc = 1; idle; inst_dest = 0; inst_src = 0; pc = 16'h1234;
    reg_dest_val = 0; reg_sp_val = 0;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // Scenario 1: puc asserted after registers hold data
    fill;
    inst_src = 16'h0004; #1;
    if (reg_src === 16'h0) $fatal(1, "FAIL: [REQ_RESET] setup failed, r2 not written");
    do_puc;
    chk_all(0);

    // Scenario 2: puc coincident with a destination write
    fill;
    @(negedge mclk);
    idle;
    inst_dest = 16'h0008; reg_dest_val = 16'hFFFF; reg_dest_wr = 1;
    puc = 1;
    @(negedge mclk);
    @(negedge mclk);
    puc = 0; idle;
    @(negedge mclk);
    chk_all(0);

    // Scenario 3: puc coincident with status register write / alu status
    fill;
    @(negedge mclk);
    idle;
    inst_dest = 16'h0004; reg_dest_val = 16'hFFFF; reg_sr_wr = 1;
    alu_stat = 4'hF; alu_stat_wr = 4'hF;
    puc = 1;
    @(negedge mclk);
    @(negedge mclk);
    puc = 0; idle;
    @(negedge mclk);
    chk_all(0);

    // Scenario 4: puc with SP write and increment
    fill;
    @(negedge mclk);
    idle;
    reg_sp_val = 16'hBEEF; reg_sp_wr = 1; reg_incr = 1; inst_src = 16'h0010;
    puc = 1;
    @(negedge mclk);
    @(negedge mclk);
    puc = 0; idle;
    @(negedge mclk);
    chk_all(0);

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
