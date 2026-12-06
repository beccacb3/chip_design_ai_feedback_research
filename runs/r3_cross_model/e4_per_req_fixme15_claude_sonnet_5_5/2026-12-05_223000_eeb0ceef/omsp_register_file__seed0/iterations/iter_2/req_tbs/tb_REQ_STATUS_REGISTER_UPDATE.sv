module tb_REQ_STATUS_REGISTER_UPDATE;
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
      if (status !== es) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status %b exp %b", status, es);
      if (gie !== m[3]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] gie %b exp %b", gie, m[3]);
      if (cpuoff !== m[4]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] cpuoff %b exp %b", cpuoff, m[4]);
      if (oscoff !== m[5]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] oscoff %b exp %b", oscoff, m[5]);
      if (scg1 !== m[7]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] scg1 %b exp %b", scg1, m[7]);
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
    $finish;
  end
endmodule
