module tb_REQ_PC_SWITCH;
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
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw=%h exp=%h (dst=%h wr=%b call=%b bw=%b val=%h)", pc_sw, exp_val, dst, wr, call, bw, val);
      if (pc_sw_wr !== exp_wr)
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr=%b exp=%b (dst=%h wr=%b call=%b bw=%b)", pc_sw_wr, exp_wr, dst, wr, call, bw);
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
    $finish;
  end
endmodule
