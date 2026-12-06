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

// ===== Requirement Group: REQ_REGISTER_INCREMENT =====
module tb_REQ_REGISTER_INCREMENT;
    reg __req_done = 1'b0;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  reg reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),
    .alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),
    .inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),.reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task cyc;
    begin @(negedge mclk); end
  endtask

  // Load a full word into register r via legal write paths
  task load(input integer r, input [15:0] v);
    begin
      inst_bw = 0;
      if (r == 1) begin
        reg_sp_val = v; reg_sp_wr = 1;
      end else begin
        inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 1;
      end
      cyc;
      reg_sp_wr = 0; reg_dest_wr = 0; inst_dest = 0;
    end
  endtask

  task rd(input integer r, output [15:0] v);
    begin
      inst_src = 16'h1 << r; reg_incr = 0; #1; v = reg_src;
    end
  endtask

  task t_inc(input integer r, input [15:0] v, input bwv);
    reg [15:0] base, got, expv, expv2, ld_exp;
    begin
      load(r, v);
      rd(r, base);
      ld_exp = v;
      if (r == 1) ld_exp[0] = 1'b0;
      if (base !== ld_exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] load r%0d got %h exp %h", r, base, ld_exp); end
      inst_bw = bwv; inst_src = 16'h1 << r; reg_incr = 1;
      cyc;
      reg_incr = 0;
      #1;
      got = reg_src;
      expv = base + (bwv ? 16'd1 : 16'd2);
      if (r == 1) begin
        expv[0] = 1'b0;
        // byte mode on SP: accept +1 then masked (spec) or +2 (SP/PC word step)
        expv2 = base + 16'd2;
        expv2[0] = 1'b0;
        if (bwv) begin
          if (got !== expv && got !== expv2)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r1 byte base %h got %h exp %h", base, got, expv); end
        end else if (got !== expv)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r1 word base %h got %h exp %h", base, got, expv); end
        if (got[0] !== 1'b0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r1 bit0 not masked, got %h", got); end
      end else begin
        if (got !== expv)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d base %h got %h exp %h", r, bwv, base, got, expv); end
      end
    end
  endtask

  integer r, b;
  reg bwv;
  reg [15:0] t;
  initial begin
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    cyc;
    for (r = 1; r < 16; r = r + 1) begin
      if (r != 2) begin
        for (b = 0; b < 2; b = b + 1) begin
          bwv = (b == 1);
          t_inc(r, 16'h1230 + r*16'h0101, bwv);
          t_inc(r, 16'h00FF, bwv);
          t_inc(r, 16'hFFFF, bwv);   // wraparound
          t_inc(r, 16'hFFFE, bwv);
          t_inc(r, 16'h0000, bwv);
        end
      end
    end

    // sr_clr: inst_src_in forced to 16'h0004, so other selected registers must not increment
    for (b = 0; b < 2; b = b + 1) begin
      load(5, 16'h5555);
      inst_bw = (b == 1); inst_src = 16'h0020; reg_sr_clr = 1; reg_incr = 1;
      cyc;
      reg_sr_clr = 0; reg_incr = 0;
      rd(5, t);
      if (t !== 16'h5555)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r5 changed under sr_clr, got %h", t); end
      load(4, 16'h0100);
      inst_bw = (b == 1); inst_src = 16'h0010; reg_sr_clr = 1; reg_incr = 1;
      cyc;
      reg_sr_clr = 0; reg_incr = 0;
      rd(4, t);
      if (t !== 16'h0100)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r4 changed under sr_clr, got %h", t); end
    end

    // Sanity: without sr_clr the same increment works afterwards
    t_inc(5, 16'h5555, 1'b0);

    $display("PASS: [REQ_REGISTER_INCREMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATUS_REGISTER_UPDATE =====
module tb_REQ_STATUS_REGISTER_UPDATE;
    reg __req_done = 1'b0;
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

  reg [15:0] m; // model of r2 observable bits

  task idle;
    begin
      alu_stat=0; alu_stat_wr=0; inst_bw=0; inst_dest=0; inst_src=0; pc=0;
      reg_dest_val=0; reg_dest_wr=0; reg_pc_call=0; reg_sp_val=0; reg_sp_wr=0;
      reg_sr_wr=0; reg_sr_clr=0; reg_incr=0;
    end
  endtask

  task chk(input [127:0] name);
    begin
      if (status !== {m[8],m[2:0]})
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status mismatch %0s got %b exp %b", name, status, {m[8],m[2:0]}); end
      if (gie !== m[3])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] gie mismatch %0s", name); end
      if (cpuoff !== m[4])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] cpuoff mismatch %0s", name); end
      if (oscoff !== m[5])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] oscoff mismatch %0s", name); end
      if (scg1 !== m[7])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] scg1 mismatch %0s", name); end
    end
  endtask

  // one cycle: apply at negedge, update model, check after posedge
  task cyc(input [3:0] as, input [3:0] aw, input wr, input [15:0] val, input clr, input [127:0] name);
    reg [15:0] n;
    begin
      @(negedge mclk);
      idle;
      alu_stat=as; alu_stat_wr=aw; reg_sr_wr=wr; reg_dest_val=val; reg_sr_clr=clr;
      n = m;
      if (clr) n = 0;
      else begin
        if (wr) n[7:3] = val[7:3];
        n[0] = aw[0] ? as[0] : wr ? val[0] : m[0];
        n[1] = aw[1] ? as[1] : wr ? val[1] : m[1];
        n[2] = aw[2] ? as[2] : wr ? val[2] : m[2];
        n[8] = aw[3] ? as[3] : wr ? val[8] : m[8];
      end
      @(posedge mclk); #1;
      m = n;
      chk(name);
    end
  endtask

  integer i, k;
  reg [3:0] oh;
  initial begin
    idle; puc = 1; m = 0;
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    // initialize via legal write, then clear
    cyc(0,0,1,16'h01FF,0,"init write");
    cyc(0,0,0,0,1,"clear");
    // clear with dirty inputs but no write enables
    cyc(0,0,1,16'h01FF,0,"sr write all");
    cyc(4'hF,0,0,16'hFFFF,1,"clear with dirty data");
    // write update
    cyc(0,0,1,16'h01FF,0,"sr write all2");
    cyc(0,0,1,16'h0000,0,"sr write zero");
    cyc(0,0,1,16'h00B8,0,"sr write upper");
    // retain
    cyc(4'hF,0,0,16'hFFFF,0,"retain");
    cyc(0,0,0,16'h0,0,"retain2");
    // clear after upper bits set
    cyc(0,0,1,16'h01FF,0,"set all");
    cyc(0,0,0,16'h0,1,"clear again");
    // per-flag ALU writes
    for (k=0;k<4;k=k+1) begin
      oh = 4'b1 << k;
      cyc(0,0,1,16'h01FF,0,"set all");
      cyc(0,oh,0,0,0,"alu write 0");
      cyc(0,0,1,16'h0000,0,"clr all");
      cyc(oh,oh,0,0,0,"alu write 1");
      cyc(0,oh,1,16'h01FF,0,"alu prio 0");
      cyc(oh,oh,1,16'h0000,0,"alu prio 1");
    end
    // random (no clear+write combos)
    for (i=0;i<300;i=i+1) begin
      if (($random & 15) == 0) cyc($random,0,0,$random,1,"rand clr");
      else cyc($random,$random,$random,$random,0,"rand");
    end
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;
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
      if (status !== {v[8], v[2], v[1], v[0]}) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status %0s got %b exp %b", n, status, {v[8], v[2], v[1], v[0]}); end
      if (gie !== v[3]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie %0s", n); end
      if (cpuoff !== v[4]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff %0s", n); end
      if (oscoff !== v[5]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff %0s", n); end
      if (scg1 !== v[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 %0s", n); end
    end
  endtask

  // Immediate cpuoff: new bit=1 must show at once; new=0 with old=0 must stay 0;
  // old=1,new=0 only checked to be known (clears after clock edge).
  task chk_imm(input [15:0] val, input [127:0] n);
    begin
      if (val[4]) begin
        if (cpuoff !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write val %h (%0s)", val, n); end
      end else if (!model[4]) begin
        if (cpuoff !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff spurious immediate val %h (%0s)", val, n); end
      end else begin
        if (cpuoff !== 1'b0 && cpuoff !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff unknown val %h (%0s)", val, n); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SOURCE_READ =====
module tb_REQ_SOURCE_READ;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 0, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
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

  reg [15:0] exp [0:15];
  integer i;
  reg [15:0] mask;
  reg [15:0] cur_r2;

  task clr_ctl;
    begin
      reg_dest_wr = 0; reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
      inst_dest = 0; alu_stat_wr = 0;
    end
  endtask

  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw = 0; inst_dest = 16'h1 << n; reg_dest_val = v; alu_stat_wr = 0;
      if (n == 1) begin reg_sp_wr = 1; reg_sp_val = v; end
      else if (n == 2) begin reg_dest_wr = 1; reg_sr_wr = 1; end
      else if (n != 0) reg_dest_wr = 1;
      @(negedge mclk);
      clr_ctl;
    end
  endtask

  task rd(input integer n);
    begin
      @(negedge mclk);
      inst_src = 16'h1 << n;
      reg_sr_clr = 0;
      #1;
      mask = (n == 2) ? 16'h01F9 : 16'hFFFF;
      if ((reg_src & mask) !== (exp[n] & mask))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] r%0d read %h expected %h", n, reg_src, exp[n]); end
    end
  endtask

  initial begin
    @(negedge mclk);
    @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    pc = 16'h1234; inst_src = 16'h0001; #1;
    if (reg_src !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 != pc"); end
    pc = 16'hABCE; #1;
    if (reg_src !== 16'hABCE) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 != new pc"); end
    for (i = 1; i < 16; i = i + 1) begin
      exp[i] = (16'h0101 * i) ^ 16'h5AA5 ^ (i << 9);
      wr(i, exp[i]);
    end
    for (i = 1; i < 16; i = i + 1) rd(i);
    for (i = 15; i >= 1; i = i - 1) rd(i);
    @(negedge mclk);
    pc = 16'h0F0E; inst_src = 16'h0001; #1;
    if (reg_src !== 16'h0F0E) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 reread"); end
    // sr_clr forces r2 read; assert only within a clock-low window
    for (i = 0; i < 16; i = i + 1) begin
      wr(2, exp[2]);
      @(negedge mclk);
      inst_src = 16'h1 << i; reg_sr_clr = 1; #1;
      if ((reg_src & 16'h01F9) !== (exp[2] & 16'h01F9))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] sr_clr src sel %0d did not read r2: %h", i, reg_src); end
      reg_sr_clr = 0;
    end
    @(negedge mclk);
    reg_sr_clr = 0;
    inst_src = 16'h0001; #1;
    if (reg_src !== pc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 after sr_clr release"); end
    $display("PASS: [REQ_SOURCE_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DESTINATION_READ =====
module tb_REQ_DESTINATION_READ;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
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

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  reg [15:0] msk [0:15];
  reg [15:0] pat [0:3];
  integer i, p;

  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n;
      reg_dest_val = v;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      inst_dest = 0;
    end
  endtask

  task rd(input integer n);
    reg [15:0] g;
    begin
      inst_dest = 16'h1 << n;
      #1;
      g = reg_dest;
      if ((g & msk[n]) !== (exp[n] & msk[n]))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h expected %h (mask %h)",
               n, g, exp[n], msk[n]); end
    end
  endtask

  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
    pc = 16'h1234; reg_dest_val = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_val = 0;
    reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    pat[0] = 16'h5A5A; pat[1] = 16'hA5A4; pat[2] = 16'h0000; pat[3] = 16'hFFFF;
    for (i = 0; i < 16; i = i + 1) msk[i] = 16'hFFFF;
    msk[1] = 16'hFFFE;  // SP bit0 forced to 0
    msk[2] = 16'h00F8;  // SR: only control bits [7:3] compared
    msk[0] = 16'hFFFF;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    for (p = 0; p < 4; p = p + 1) begin
      for (i = 1; i < 16; i = i + 1) begin
        exp[i] = (pat[p] ^ (16'h1111 * i) ^ (i << 3)) & 16'hFFFF;
        wr(i, exp[i]);
      end
      // r0 follows pc
      pc = 16'h1234 + p; exp[0] = pc; rd(0);
      pc = 16'hBEEF; exp[0] = pc; rd(0);
      pc = 16'h0000; exp[0] = pc; rd(0);
      pc = 16'hFFFE; exp[0] = pc; rd(0);
      // all registers, with inst_src also varied
      for (i = 0; i < 16; i = i + 1) begin
        inst_src = 16'h8000 >> i;
        rd(i);
      end
      // pc change does not affect others
      pc = 16'h5555; exp[0] = pc;
      for (i = 15; i >= 0; i = i - 1) rd(i);
    end
    inst_dest = 0;
    $display("PASS: [REQ_DESTINATION_READ]");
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
    tb_REQ_REGISTER_INCREMENT u_REQ_REGISTER_INCREMENT();
    tb_REQ_STATUS_REGISTER_UPDATE u_REQ_STATUS_REGISTER_UPDATE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_SOURCE_READ u_REQ_SOURCE_READ();
    tb_REQ_DESTINATION_READ u_REQ_DESTINATION_READ();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_REGISTER_INCREMENT.__req_done && u_REQ_STATUS_REGISTER_UPDATE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_SOURCE_READ.__req_done && u_REQ_DESTINATION_READ.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
