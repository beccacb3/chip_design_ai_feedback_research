module tb_REQ_DEST_REGISTER_WRITE;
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

  function [15:0] calc(input integer r, input bw, input [15:0] v);
    reg [15:0] t;
    begin
      t = bw ? {8'h00, v[7:0]} : v;
      if (r == 1) t[0] = 1'b0;
      calc = t;
    end
  endfunction

  task check(input integer r, input [15:0] e, input [255:0] what);
    begin
      inst_src = 16'h1 << r;
      inst_dest = 16'h1 << r;
      #1;
      if (reg_src !== e)
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_src r%0d got %h exp %h", r, reg_src, e);
      if (reg_dest !== e)
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_dest r%0d got %h exp %h", r, reg_dest, e);
    end
  endtask

  task wr(input integer r, input bw, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw = bw; inst_dest = 16'h1 << r; inst_src = 16'h1 << r;
      reg_dest_val = v; reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      exp[r] = calc(r, bw, v);
      check(r, exp[r], "w");
    end
  endtask

  task wr_nowe(input integer r, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw = 0; inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 0;
      @(negedge mclk);
      check(r, exp[r], "nowe");
    end
  endtask

  integer r;
  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
    pc = 16'h0; reg_dest_val = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_val = 0;
    reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    for (i = 0; i < 16; i = i + 1) exp[i] = 0;
    for (r = 3; r < 16; r = r + 1) begin
      check(r, 16'h0, "rst");
    end
    check(1, 16'h0, "rst");

    for (r = 1; r < 16; r = r + 1) begin
      if (r != 2) begin
        wr(r, 0, 16'hA5C3 ^ (r * 16'h1111));
        wr(r, 1, 16'h5A96 ^ (r * 16'h0101));
      end
    end
    // byte write with nonzero upper byte over a word-filled register
    wr(3, 0, 16'hFFFF);
    wr(3, 1, 16'hFF12);
    wr(3, 1, 16'h1234);
    // odd stack pointer
    wr(1, 0, 16'h1235);
    wr(1, 0, 16'hFFFF);
    wr(1, 1, 16'hABF7);
    wr(1, 1, 16'h0001);
    wr(1, 0, 16'h8001);
    // no write enable: values unchanged
    for (r = 1; r < 16; r = r + 1)
      if (r != 2) wr_nowe(r, 16'hDEAD);
    // final verification that no register was disturbed
    for (r = 1; r < 16; r = r + 1)
      if (r != 2) check(r, exp[r], "final");

    $display("PASS: [REQ_DEST_REGISTER_WRITE]");
    $finish;
  end
endmodule
