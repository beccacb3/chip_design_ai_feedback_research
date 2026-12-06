`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h1234;
  reg mclk = 0, puc = 0;
  reg [15:0] reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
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

  integer i;

  task clk; begin @(posedge mclk); #1; end endtask

  task idle; begin
    reg_dest_wr = 0; reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    alu_stat_wr = 0; inst_dest = 0;
  end endtask

  task wr(input integer r, input [15:0] v); begin
    inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 1;
    clk; reg_dest_wr = 0; inst_dest = 0;
  end endtask

  task fill; begin
    for (i = 1; i < 16; i = i + 1) wr(i, 16'hA5A5 ^ (i * 16'h1111) | 16'h0101);
    // SR set with all bits
    inst_dest = 16'h4; reg_dest_val = 16'hFFFF; reg_sr_wr = 1; clk; reg_sr_wr = 0; inst_dest = 0;
  end endtask

  task check_zero; begin
    for (i = 1; i < 16; i = i + 1) begin
      inst_src = 16'h1 << i; inst_dest = 16'h1 << i; #1;
      if (reg_src !== 16'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_src r%0d not zero: %h", i, reg_src); end
      if (reg_dest !== 16'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_dest r%0d not zero: %h", i, reg_dest); end
    end
    if (status !== 4'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] status not zero"); end
    if (cpuoff !== 0 || gie !== 0 || oscoff !== 0 || scg1 !== 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] control bits not zero"); end
    inst_src = 0; inst_dest = 0;
  end endtask

  task do_puc; begin
    #2 puc = 1; #2; clk; clk; puc = 0; #1;
  end endtask

  initial begin
    // initial reset to get defined state
    puc = 1; clk; clk; puc = 0; #1;
    // puc_asserted
    fill;
    do_puc;
    check_zero;
    // puc_with_dest_write
    fill;
    #2 puc = 1;
    inst_dest = 16'h0020; reg_dest_val = 16'hBEEF; reg_dest_wr = 1;
    clk; clk; puc = 0; #1;
    idle;
    check_zero;
    // puc_with_sr_write
    fill;
    #2 puc = 1;
    inst_dest = 16'h0004; reg_dest_val = 16'hFFFF; reg_sr_wr = 1;
    alu_stat = 4'hF; alu_stat_wr = 4'hF;
    clk; clk; puc = 0; #1;
    idle;
    check_zero;
    // stays zero after puc release with no writes
    clk; clk;
    check_zero;
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;
  reg mclk=0, puc=0, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=16'h1234, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;
  reg [15:0] model [0:15];
  integer i, k, b;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task rd(input integer r, output [15:0] v);
    begin
      inst_src = 16'h1 << r; inst_dest = 16'h1 << r;
      #1;
      v = reg_src;
      if (reg_dest !== reg_src)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_dest != reg_src r%0d", r); end
    end
  endtask

  task chk_all;
    reg [15:0] v;
    integer j;
    begin
      for (j=3; j<16; j=j+1) begin
        rd(j, v);
        if (v !== model[j])
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r%0d got %h exp %h", j, v, model[j]); end
      end
      rd(1, v);
      if (v !== model[1])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r1 got %h exp %h", v, model[1]); end
    end
  endtask

  task wr(input integer r, input bw, input [15:0] val, input en);
    reg [15:0] v, e;
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << r; inst_src = 16'h1 << r;
      inst_bw = bw; reg_dest_val = val; reg_dest_wr = en;
      @(negedge mclk);
      reg_dest_wr = 0;
      if (en) begin
        e = bw ? (val & 16'h00FF) : val;
        if (r == 1) e = e & 16'hFFFE;
        model[r] = e;
      end
      rd(r, v);
      if (v !== model[r])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r%0d bw=%0d en=%0d val=%h got %h exp %h", r, bw, en, val, v, model[r]); end
      chk_all;
    end
  endtask

  initial begin
    puc = 1;
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    for (i=0; i<16; i=i+1) model[i] = 0;
    @(negedge mclk);
    chk_all;
    for (k=0; k<16; k=k+1) begin
      i = (k==0) ? 1 : (k+2 > 15 ? 0 : k+2);
      if (k==0) i = 1;
      else if (k==1) i = 3;
      else i = k+2;
      if (i <= 15) begin
        for (b=0; b<2; b=b+1) begin
          wr(i, b, 16'hA5C3 ^ (i*16'h0111), 1);
          wr(i, b, 16'hFFFF, 1);
          wr(i, b, 16'h8001, 1);
          wr(i, b, 16'h1234, 0);
        end
      end
    end
    // r1 odd cases
    wr(1, 0, 16'h0001, 1);
    wr(1, 0, 16'hFFFF, 1);
    wr(1, 0, 16'h1235, 1);
    wr(1, 1, 16'hABFF, 1);
    wr(1, 1, 16'h12FD, 1);
    // byte with nonzero upper byte across registers
    for (i=3; i<16; i=i+1) wr(i, 1, 16'hDE00 | i | 16'h0080, 1);
    $display("PASS: [REQ_DEST_REGISTER_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
    reg __req_done = 1'b0;
  reg mclk=0, puc=0, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=16'h0002, inst_src=16'h0002, pc=16'h0100, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;
  reg [15:0] exp_sp;

  task check(input [255:0] name);
    begin
      if (reg_src !== exp_sp || reg_dest !== exp_sp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %0s: src=%h dest=%h exp=%h", name, reg_src, reg_dest, exp_sp); end
    end
  endtask

  // one cycle: drive at negedge, check after posedge
  task cyc(input p, input spw, input dw, input inc, input bw,
           input [15:0] spv, input [15:0] dv, input [255:0] name);
    reg [15:0] dvin;
    begin
      @(negedge mclk);
      puc=p; reg_sp_wr=spw; reg_dest_wr=dw; reg_incr=inc; inst_bw=bw;
      reg_sp_val=spv; reg_dest_val=dv; inst_dest=16'h0002; inst_src=16'h0002;
      dvin = bw ? {8'h00, dv[7:0]} : dv;
      if (p) exp_sp = 16'h0000;
      else if (dw) exp_sp = {dvin[15:1],1'b0};
      else if (spw) exp_sp = {spv[15:1],1'b0};
      else if (inc) exp_sp = {(exp_sp + (bw ? 16'd1 : 16'd2)) >> 1, 1'b0};
      @(posedge mclk); #2;
      check(name);
    end
  endtask

  integer i;
  initial begin
    cyc(1,0,0,0,0,16'h0,16'h0,"reset");
    cyc(0,1,0,0,0,16'h1234,16'h0,"sp_write_even");
    cyc(0,1,0,0,0,16'h4321,16'h0,"sp_write_odd");
    cyc(0,1,0,0,0,16'hFFFF,16'h0,"sp_write_ffff");
    cyc(0,1,0,0,0,16'h0001,16'h0,"sp_write_one");
    cyc(0,1,0,0,1,16'h2001,16'h0,"sp_write_bw");
    cyc(0,1,0,1,0,16'h3001,16'h0,"sp_over_inc_word");
    cyc(0,1,0,1,1,16'h5557,16'h0,"sp_over_inc_byte");
    cyc(0,0,0,1,0,16'h0,16'h0,"inc_word");
    cyc(0,0,0,0,0,16'h0,16'h0,"hold");
    cyc(0,0,0,0,0,16'h9999,16'h0,"no_write_hold");
    cyc(0,1,1,0,0,16'h1111,16'h2223,"dest_priority");
    cyc(0,1,1,1,0,16'h1111,16'h3335,"dest_priority_inc");
    cyc(0,1,1,0,1,16'h1111,16'hAB77,"dest_priority_byte");
    cyc(0,0,1,0,0,16'h1111,16'h6666,"dest_only");
    cyc(0,1,0,0,0,16'h7770,16'h0,"sp_write_again");
    cyc(1,1,0,0,0,16'h7770,16'h0,"reset_over_sp");
    cyc(1,1,1,1,0,16'h7770,16'h8888,"reset_over_all");
    for (i=0;i<8;i=i+1)
      cyc(0,1,0,i[0],i[1],16'h0F01 + i*16'h1111,16'h0,"loop_sp");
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
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),
    .status(status),.alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),
    .inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),
    .reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task clk; begin @(posedge mclk); #1; end endtask

  task idle; begin
    reg_dest_wr=0; reg_sp_wr=0; reg_incr=0; reg_sr_clr=0; reg_sr_wr=0;
    inst_dest=0; inst_src=0; inst_bw=0;
  end endtask

  task load(input integer r, input [15:0] v); begin
    idle;
    if (r==1) begin reg_sp_val=v; reg_sp_wr=1; end
    else begin inst_dest=16'h1<<r; reg_dest_val=v; reg_dest_wr=1; end
    clk; idle;
  end endtask

  task rd(input integer r, output [15:0] v); begin
    idle; inst_src=16'h1<<r; #1; v=reg_src; inst_src=0;
  end endtask

  task incr(input integer r, input bw); begin
    idle; inst_src=16'h1<<r; inst_bw=bw; reg_incr=1; clk; idle;
  end endtask

  // Generic: expected computed independently in TB
  task test(input integer r, input bw, input [15:0] v);
    reg [15:0] exp, got, base;
    begin
      load(r, v);
      rd(r, base);
      if (r==1) begin
        if (base !== (v & 16'hFFFE)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] r%0d load mismatch",r); end
      end else if (base !== v) begin if (!__req_done) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] r%0d load mismatch",r); end
      exp = base + (bw ? 16'd1 : 16'd2);
      if (r==1) exp = exp & 16'hFFFE;
      incr(r, bw);
      rd(r, got);
      if (got !== exp) begin if (!__req_done) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d v=%h exp=%h got=%h",r,bw,v,exp,got); end
    end
  endtask

  // Hard-coded expectation
  task test_exp(input integer r, input bw, input [15:0] v, input [15:0] e);
    reg [15:0] got;
    begin
      load(r, v);
      incr(r, bw);
      rd(r, got);
      if (got !== e) begin if (!__req_done) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] wrap r%0d bw=%0d v=%h exp=%h got=%h",r,bw,v,e,got); end
    end
  endtask

  // sr_clr: inst_src_in forced to r2 selection, so inst_src register must not increment
  task test_srclr(input integer r, input bw);
    reg [15:0] got;
    reg [15:0] v;
    begin
      v = 16'h0300 + r*2;
      load(r, v);
      idle; inst_src=16'h1<<r; inst_bw=bw; reg_sr_clr=1; reg_incr=1; clk; idle;
      rd(r, got);
      if (got !== v) begin if (!__req_done) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] sr_clr r%0d bw=%0d incremented exp=%h got=%h",r,bw,v,got); end
      // control: without sr_clr it increments
      incr(r, bw);
      rd(r, got);
      v = v + (bw ? 16'd1 : 16'd2);
      if (r==1) v = v & 16'hFFFE;
      if (got !== v) begin if (!__req_done) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] post-sr_clr control r%0d bw=%0d exp=%h got=%h",r,bw,v,got); end
    end
  endtask

  integer r, b;
  initial begin
    repeat(2) clk;
    puc=0; clk;
    for (r=1; r<16; r=r+1) if (r!=2)
      for (b=0; b<2; b=b+1) begin
        test(r, b, 16'h1234);
        test(r, b, 16'h00FF);
        test(r, b, 16'h4001);
        test(r, b, 16'h7FFF);
      end
    // wraparound, explicit expectations
    for (r=3; r<16; r=r+1) if (r==3 || r==5 || r==15 || r==8) begin
      test_exp(r, 1, 16'hFFFF, 16'h0000);
      test_exp(r, 0, 16'hFFFF, 16'h0001);
      test_exp(r, 0, 16'hFFFE, 16'h0000);
      test_exp(r, 1, 16'hFFFE, 16'hFFFF);
    end
    // r1: bit0 masked
    test_exp(1, 1, 16'hFFFE, 16'hFFFE);
    test_exp(1, 0, 16'hFFFE, 16'h0000);
    test_exp(1, 1, 16'hFFFF, 16'hFFFE);
    test_exp(1, 0, 16'hFFFF, 16'h0000);
    test_exp(1, 1, 16'h0000, 16'h0000);
    test_exp(1, 0, 16'h0000, 16'h0002);
    // sr_clr cases
    for (r=1; r<16; r=r+1) if (r!=2)
      for (b=0; b<2; b=b+1)
        test_srclr(r, b);
    $display("PASS: [REQ_REGISTER_INCREMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATUS_REGISTER_UPDATE =====
module tb_REQ_STATUS_REGISTER_UPDATE;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 0, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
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

  reg [8:0] m; // bit8 V, 7 scg1, 5 oscoff, 4 cpuoff, 3 gie, 2 n, 1 z, 0 c
  integer i;

  task check;
    reg [3:0] es;
    begin
      es = {m[8], m[2], m[1], m[0]};
      if (status !== es) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status %b exp %b", status, es); end
      if (gie !== m[3]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] gie %b exp %b", gie, m[3]); end
      if (cpuoff !== m[4]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] cpuoff %b exp %b", cpuoff, m[4]); end
      if (oscoff !== m[5]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] oscoff %b exp %b", oscoff, m[5]); end
      if (scg1 !== m[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] scg1 %b exp %b", scg1, m[7]); end
    end
  endtask

  // clr is applied alone (no other write enables) as the spec defines it
  task cyc(input clr, input dw, input srw, input [3:0] as, input [3:0] aw, input [15:0] v);
    reg wr, dw_e, srw_e;
    reg [3:0] aw_e;
    reg [8:0] n;
    begin
      dw_e = clr ? 1'b0 : dw;
      srw_e = clr ? 1'b0 : srw;
      aw_e = clr ? 4'h0 : aw;
      @(negedge mclk);
      reg_sr_clr = clr; reg_dest_wr = dw_e; reg_sr_wr = srw_e;
      alu_stat = as; alu_stat_wr = aw_e; reg_dest_val = v;
      inst_dest = 16'h0004; inst_src = 16'h0000; inst_bw = 0;
      wr = dw_e | srw_e;
      n = m;
      if (clr) n = 0;
      else begin
        if (aw_e[0]) n[0] = as[0]; else if (wr) n[0] = v[0];
        if (aw_e[1]) n[1] = as[1]; else if (wr) n[1] = v[1];
        if (aw_e[2]) n[2] = as[2]; else if (wr) n[2] = v[2];
        if (aw_e[3]) n[8] = as[3]; else if (wr) n[8] = v[8];
        if (wr) n[7:3] = v[7:3];
      end
      m = n;
      @(negedge mclk);
      check;
      reg_sr_clr = 0; reg_dest_wr = 0; reg_sr_wr = 0; alu_stat_wr = 0;
    end
  endtask

  initial begin
    m = 0;
    puc = 1;
    repeat (3) @(negedge mclk);
    check;
    puc = 0;
    @(negedge mclk);
    check;
    // write all bits via dest write
    cyc(0, 1, 0, 0, 0, 16'hFFFF);
    // retain
    cyc(0, 0, 0, 4'h0, 4'h0, 16'h0000);
    cyc(0, 0, 0, 4'hF, 4'h0, 16'h0000);
    cyc(0, 0, 0, 4'hF, 4'h0, 16'hFFFF);
    // clear
    cyc(1, 0, 0, 0, 0, 16'hFFFF);
    cyc(0, 0, 0, 0, 0, 0);
    // write via reg_sr_wr
    cyc(0, 0, 1, 0, 0, 16'h01FF);
    cyc(1, 0, 0, 4'hF, 4'h0, 16'hFFFF);
    // per-flag ALU write 0/1 and ALU priority over dest write
    for (i = 0; i < 4; i = i + 1) begin
      cyc(0, 1, 0, 0, 0, 16'h01FF);
      cyc(0, 0, 0, 4'h0, 4'b0001 << i, 0);
      cyc(0, 0, 0, 4'hF, 4'b0001 << i, 0);
      cyc(1, 0, 0, 0, 0, 0);
      cyc(0, 0, 0, 4'hF, 4'b0001 << i, 0);
      cyc(0, 0, 0, 4'h0, 4'b0001 << i, 0);
      cyc(0, 1, 0, 4'h0, 4'b0001 << i, 16'hFFFF);
      cyc(0, 1, 0, 4'hF, 4'b0001 << i, 16'h0000);
      cyc(0, 0, 1, 4'hF, 4'b0001 << i, 16'h0000);
    end
    // random
    for (i = 0; i < 300; i = i + 1)
      cyc(($random % 8) == 0, $random, $random, $random, $random, $random);
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;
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
      if (status !== es) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status %h exp %h val %h", status, es, v); end
      if (gie !== v[3]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie val %h", v); end
      if (cpuoff !== v[4]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff val %h", v); end
      if (oscoff !== v[5]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff val %h", v); end
      if (scg1 !== v[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 val %h", v); end
    end
  endtask

  // Write SR via dest path; immediate cpuoff checked only when new bit4 is 1
  task wr(input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h0004; reg_dest_wr = 1; reg_dest_val = v;
      #1;
      if (v[4] && cpuoff !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write val %h", v); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SOURCE_READ =====
module tb_REQ_SOURCE_READ;
    reg __req_done = 1'b0;
  reg mclk=0, puc=1, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),
    .alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),
    .inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),.reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i, k;
  reg [15:0] got, r2ref;

  task chk(input [15:0] e, input [15:0] g, input integer n);
    begin
      if (e !== g) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] reg %0d exp %h got %h", n, e, g); end
    end
  endtask

  task rd(input integer n);
    begin
      inst_src = 16'h1 << n;
      #1;
      got = reg_src;
    end
  endtask

  initial begin
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // write r3..r15 via destination path
    for (i=3;i<16;i=i+1) begin
      inst_dest = 16'h1 << i;
      reg_dest_val = 16'h1111*(i%15+1) ^ (16'h0A05 + i);
      exp[i] = reg_dest_val;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
    end
    inst_dest = 0;

    // write r1 via SP path
    reg_sp_val = 16'hBEE0;
    reg_sp_wr = 1;
    @(negedge mclk);
    reg_sp_wr = 0;
    exp[1] = 16'hBEE0;

    // write r2 via dest path
    inst_dest = 16'h0004;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 0;

    // read r0 follows pc
    for (k=0;k<4;k=k+1) begin
      pc = 16'h1234 + k*16'h1111;
      rd(0);
      chk(pc, got, 0);
    end

    // read r1, r3..r15 twice
    rd(1); chk(exp[1], got, 1);
    for (i=3;i<16;i=i+1) begin
      rd(i); chk(exp[i], got, i);
      rd(i); chk(exp[i], got, i);
    end

    // read r2 and capture reference
    rd(2);
    r2ref = got;
    rd(2);
    chk(r2ref, got, 2);

    // sr_clr forces r2 selection
    reg_sr_clr = 1;
    for (i=0;i<16;i=i+1) begin
      inst_src = 16'h1 << i;
      #1;
      chk(r2ref, reg_src, 100+i);
    end
    inst_src = 16'h0020;
    #1;
    chk(r2ref, reg_src, 105);
    reg_sr_clr = 0;
    #1;
    chk(exp[5], reg_src, 5);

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

  omsp_register_file dut (
    .cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src),
    .scg1(scg1), .status(status), .alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr),
    .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  localparam [15:0] SR_MASK = 16'h01BF; // C,Z,N,GIE,CPUOFF,OSCOFF,SCG1,V

  reg [15:0] exp [0:15];
  integer i, k;
  reg [15:0] val;
  reg [15:0] tmp;

  // Check reg_dest for register n against the tracked expected value
  task chk(input integer n);
    begin
      inst_dest = 16'h1 << n;
      #1;
      if (n == 2) begin
        if (reg_dest[0] !== status[0] || reg_dest[1] !== status[1] ||
            reg_dest[2] !== status[2] || reg_dest[8] !== status[3] ||
            reg_dest[3] !== gie || reg_dest[4] !== cpuoff ||
            reg_dest[5] !== oscoff || reg_dest[7] !== scg1)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] r2 read inconsistent with flag outputs %h", reg_dest); end
        tmp = reg_dest & SR_MASK;
        if (tmp !== (exp[2] & SR_MASK))
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] r2 read %h exp %h", reg_dest, exp[2] & SR_MASK); end
      end else if (reg_dest !== exp[n])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h exp %h", n, reg_dest, exp[n]); end
    end
  endtask

  // Write register n via legal destination write, update expected model
  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n;
      reg_dest_val = v;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      if (n == 1) exp[n] = v & 16'hFFFE; // SP bit0 always 0
      else exp[n] = v;
    end
  endtask

  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0;
    inst_src = 0; pc = 16'h1234; reg_dest_val = 0; reg_sp_val = 0;
    reg_dest_wr = 0; reg_pc_call = 0; reg_sp_wr = 0; reg_sr_wr = 0;
    reg_sr_clr = 0; reg_incr = 0;
    for (i = 0; i < 16; i = i + 1) exp[i] = 16'h0000;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // r0 follows pc
    for (i = 0; i < 6; i = i + 1) begin
      case (i)
        0: pc = 16'h0000;
        1: pc = 16'hFFFE;
        2: pc = 16'hA5A4;
        3: pc = 16'h5A5A;
        4: pc = 16'h0001;
        default: pc = 16'h8000;
      endcase
      exp[0] = pc;
      chk(0);
    end

    // Two patterns per register (r1, r3..r15), read back each time
    for (k = 0; k < 2; k = k + 1) begin
      for (i = 1; i < 16; i = i + 1) begin
        if (i != 2) begin
          val = (k == 0) ? (16'h1111 * i + 16'h0203 + i) : ~(16'h1111 * i + 16'h0203 + i);
          wr(i, val);
          chk(i);
        end
      end
      // all registers retain distinct values after the pass
      for (i = 0; i < 16; i = i + 1)
        if (i != 2) chk(i);
    end

    // r2 patterns
    for (k = 0; k < 4; k = k + 1) begin
      case (k)
        0: val = 16'h0108;
        1: val = 16'h00B7;
        2: val = 16'h0000;
        default: val = 16'h01BF;
      endcase
      wr(2, val);
      chk(2);
    end
    wr(2, 16'h0108);

    // Read all, forward then reverse
    pc = 16'hC0DE; exp[0] = pc;
    for (i = 0; i < 16; i = i + 1) chk(i);
    for (i = 15; i >= 0; i = i - 1) chk(i);

    // r0 still follows pc after other activity
    pc = 16'hBEEF; exp[0] = pc; chk(0);
    pc = 16'h0002; exp[0] = pc; chk(0);

    $display("PASS: [REQ_DESTINATION_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc = 0;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h1234, reg_dest_val = 0, reg_sp_val = 0;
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

  task automatic check(input [15:0] dst, input [15:0] val, input bw, input wr, input call);
    reg [15:0] exp_val;
    reg exp_wr;
    begin
      @(negedge mclk);
      inst_dest = dst; reg_dest_val = val; inst_bw = bw;
      reg_dest_wr = wr; reg_pc_call = call;
      #2;
      exp_val = bw ? {8'h00, val[7:0]} : val;
      exp_wr = (dst[0] & wr) | call;
      if (pc_sw !== exp_val)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw=%h exp=%h (dst=%h val=%h bw=%b wr=%b call=%b)",
               pc_sw, exp_val, dst, val, bw, wr, call); end
      if (pc_sw_wr !== exp_wr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr=%b exp=%b (dst=%h wr=%b call=%b)",
               pc_sw_wr, exp_wr, dst, wr, call); end
    end
  endtask

  integer i;
  initial begin
    // pc_write_word_mode
    check(16'h0001, 16'hABCD, 0, 1, 0);
    // pc_write_byte_mode
    check(16'h0001, 16'hABCD, 1, 1, 0);
    check(16'h0001, 16'hFF80, 1, 1, 0);
    // PC dest, no write
    check(16'h0001, 16'h5555, 0, 0, 0);
    // non-PC dest writes
    check(16'h0002, 16'h1234, 0, 1, 0);
    check(16'h8000, 16'h1234, 1, 1, 0);
    // pc_call_active
    check(16'h0004, 16'hBEEF, 0, 0, 1);
    check(16'h0004, 16'hBEEF, 1, 1, 1);
    check(16'h0001, 16'hCAFE, 0, 0, 1);
    check(16'h0000, 16'hCAFE, 0, 0, 0);
    // random
    for (i = 0; i < 300; i = i + 1)
      check(16'h0001 << ($urandom % 16), $urandom, $urandom % 2, $urandom % 2, $urandom % 2);
    check(16'h0000, $urandom, $urandom % 2, 1, 0);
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
