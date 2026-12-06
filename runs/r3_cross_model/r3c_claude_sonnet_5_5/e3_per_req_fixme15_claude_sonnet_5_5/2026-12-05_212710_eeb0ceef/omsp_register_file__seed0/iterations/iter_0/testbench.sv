`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
        if (reg_src !== 16'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_src r%0d not zero: %h", k, reg_src); end
        if (reg_dest !== 16'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_dest r%0d not zero: %h", k, reg_dest); end
      end
      if (status !== 4'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] status not zero: %h", status); end
      if (cpuoff !== 0 || gie !== 0 || oscoff !== 0 || scg1 !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] control bits not zero"); end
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
    if (reg_src === 16'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] setup failed, r2 not written"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h1234, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut (.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc), .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr), .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] model [0:15];
  integer i, k;

  task check_reg(input integer r);
    begin
      inst_src = 16'h1 << r;
      inst_dest = 16'h1 << r;
      #1;
      if (reg_src !== model[r])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_src r%0d got %h exp %h", r, reg_src, model[r]); end
      if (reg_dest !== model[r])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_dest r%0d got %h exp %h", r, reg_dest, model[r]); end
    end
  endtask

  task check_all;
    integer j;
    begin
      for (j = 1; j < 16; j = j + 1)
        if (j != 2) check_reg(j);
    end
  endtask

  task wr(input integer r, input bw, input [15:0] v, input en);
    reg [15:0] e;
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << r;
      inst_bw = bw;
      reg_dest_val = v;
      reg_dest_wr = en;
      @(negedge mclk);
      reg_dest_wr = 0;
      if (en) begin
        e = bw ? {8'h00, v[7:0]} : v;
        if (r == 1) e = e & 16'hFFFE;
        model[r] = e;
      end
      #1;
      check_all;
    end
  endtask

  initial begin
    puc = 1;
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    for (i = 0; i < 16; i = i + 1) model[i] = 0;
    @(negedge mclk);
    check_all;
    for (i = 1; i < 16; i = i + 1) begin
      if (i != 2) begin
        wr(i, 0, 16'hA5C3 ^ (i * 16'h1111), 1);  // word write
        wr(i, 1, 16'hF2B7 ^ (i * 16'h0101), 1);  // byte write, nonzero upper byte
        wr(i, 0, 16'hFFFF, 1);
        wr(i, 1, 16'hFFFF, 1);
        wr(i, 0, 16'h5555, 1);
        wr(i, 0, 16'hFFFF, 0);                   // disabled write
        wr(i, 1, 16'hABCD, 0);
      end
    end
    // odd SP
    wr(1, 0, 16'h1235, 1);
    if (model[1] !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] model sp"); end
    wr(1, 1, 16'hFF81, 1);
    wr(1, 0, 16'h0001, 1);
    wr(1, 0, 16'hFFFF, 1);
    // re-write all to check isolation
    for (k = 15; k >= 1; k = k - 1)
      if (k != 2) wr(k, 0, 16'h1000 + k * 16'h0111, 1);
    $display("PASS: [REQ_DEST_REGISTER_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %0s: src got %h exp %h", name, reg_src, exp); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h4000, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut (
    .cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw), .pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  integer checks = 0;

  task check(input [15:0] dst, input wr, input call, input bw, input [15:0] val);
    reg [15:0] exp_val;
    reg exp_wr;
    begin
      inst_dest = dst; reg_dest_wr = wr; reg_pc_call = call; inst_bw = bw; reg_dest_val = val;
      #2;
      exp_val = bw ? {8'h00, val[7:0]} : val;
      exp_wr = (dst[0] & wr) | call;
      if (pc_sw !== exp_val)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw=%h exp=%h (dst=%h wr=%b call=%b bw=%b val=%h)", pc_sw, exp_val, dst, wr, call, bw, val); end
      if (pc_sw_wr !== exp_wr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr=%b exp=%b (dst=%h wr=%b call=%b bw=%b)", pc_sw_wr, exp_wr, dst, wr, call, bw); end
      checks = checks + 1;
      #2;
    end
  endtask

  integer i, w, c, b, v;
  reg [15:0] vals [0:4];
  reg [15:0] d;

  initial begin
    vals[0] = 16'hABCD; vals[1] = 16'h1234; vals[2] = 16'hFFFF; vals[3] = 16'h0000; vals[4] = 16'h80FE;
    repeat (3) @(posedge mclk);
    #1 puc = 0;
    @(negedge mclk);
    for (i = 0; i < 17; i = i + 1) begin
      d = (i == 16) ? 16'h0000 : (16'h1 << i);
      for (w = 0; w < 2; w = w + 1)
        for (c = 0; c < 2; c = c + 1)
          for (b = 0; b < 2; b = b + 1)
            for (v = 0; v < 5; v = v + 1)
              check(d, w[0], c[0], b[0], vals[v]);
    end
    // explicit named scenarios
    check(16'h0001, 1, 0, 0, 16'hBEEF);
    check(16'h0001, 1, 0, 1, 16'hBEEF);
    check(16'h0001, 0, 0, 0, 16'hBEEF);
    check(16'h0002, 1, 1, 0, 16'h1357);
    check(16'h0000, 0, 1, 1, 16'h2468);
    check(16'h0002, 1, 0, 0, 16'h1357);
    $display("PASS: [REQ_PC_SWITCH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
