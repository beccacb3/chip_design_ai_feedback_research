`timescale 1ns/1ps
module tb;
  reg mclk = 0;
  reg puc, inst_bw, reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  reg [3:0] alu_stat, alu_stat_wr;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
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

  reg [15:0] m [0:15];
  reg [15:0] nx [0:15];
  integer i, n;
  integer di, si;

  task check_comb(input [255:0] tag);
    reg [15:0] sin, dval, esrc, edst, r2;
    reg r2wr, ecpu;
    integer k;
    begin
      sin = reg_sr_clr ? 16'h0004 : inst_src;
      dval = inst_bw ? {8'h00, reg_dest_val[7:0]} : reg_dest_val;
      esrc = 0; edst = 0;
      for (k = 0; k < 16; k = k + 1) begin
        if (sin[k]) esrc = esrc | (k==0 ? pc : m[k]);
        if (inst_dest[k]) edst = edst | (k==0 ? pc : m[k]);
      end
      r2 = m[2];
      r2wr = inst_dest[2] & reg_dest_wr;
      ecpu = r2[4] | (r2wr & dval[4]);
      if (reg_src !== esrc) $fatal(1, "FAIL: [REQ_SOURCE_READ] reg_src %h exp %h (%0s)", reg_src, esrc, tag);
      if (reg_dest !== edst) $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest %h exp %h (%0s)", reg_dest, edst, tag);
      if (status !== {r2[8], r2[2], r2[1], r2[0]}) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status %h r2 %h (%0s)", status, r2, tag);
      if (gie !== r2[3]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie (%0s)", tag);
      if (oscoff !== r2[5]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff (%0s)", tag);
      if (scg1 !== r2[7]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 (%0s)", tag);
      if (cpuoff !== ecpu) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff %b exp %b dest=%h dwr=%b bw=%b val=%h (%0s)", cpuoff, ecpu, inst_dest, reg_dest_wr, inst_bw, reg_dest_val, tag);
      if (pc_sw !== dval) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw %h exp %h (%0s)", pc_sw, dval, tag);
      if (pc_sw_wr !== ((inst_dest[0] & reg_dest_wr) | reg_pc_call))
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr (%0s)", tag);
    end
  endtask

  task cycle;
    reg [15:0] sin, dval, esrc, r2, t;
    reg r2wr, c, z, ng, v;
    integer k;
    begin
      if (puc) begin
        for (k = 0; k < 16; k = k + 1) m[k] = 0;
        #1;
        check_comb("puc");
        @(posedge mclk); #1;
        check_comb("puc2");
      end else begin
        #1;
        check_comb("pre");
        sin = reg_sr_clr ? 16'h0004 : inst_src;
        dval = inst_bw ? {8'h00, reg_dest_val[7:0]} : reg_dest_val;
        esrc = 0;
        for (k = 0; k < 16; k = k + 1) if (sin[k]) esrc = esrc | (k==0 ? pc : m[k]);
        for (k = 0; k < 16; k = k + 1) nx[k] = m[k];
        t = esrc + (inst_bw ? 16'd1 : 16'd2);
        for (k = 3; k < 16; k = k + 1) begin
          if (inst_dest[k] & reg_dest_wr) nx[k] = dval;
          else if (sin[k] & reg_incr) nx[k] = t;
        end
        if (inst_dest[1] & reg_dest_wr) nx[1] = dval & 16'hfffe;
        else if (reg_sp_wr)             nx[1] = reg_sp_val & 16'hfffe;
        else if (sin[1] & reg_incr)     nx[1] = t & 16'hfffe;
        r2 = m[2];
        r2wr = inst_dest[2] & reg_dest_wr;
        c  = alu_stat_wr[0] ? alu_stat[0] : r2wr ? dval[0] : r2[0];
        z  = alu_stat_wr[1] ? alu_stat[1] : r2wr ? dval[1] : r2[1];
        ng = alu_stat_wr[2] ? alu_stat[2] : r2wr ? dval[2] : r2[2];
        v  = alu_stat_wr[3] ? alu_stat[3] : r2wr ? dval[8] : r2[8];
        if (reg_sr_clr) nx[2] = 0;
        else nx[2] = {7'h0, v, (r2wr ? dval[7:3] : r2[7:3]), ng, z, c};
        @(posedge mclk); #1;
        for (k = 1; k < 16; k = k + 1) m[k] = nx[k];
        check_comb("post");
      end
    end
  endtask

  task setin(input p, input bw, input dwr, input call, input spwr, input srwr_unused, input clr, input inc,
             input integer d, input integer s, input [15:0] dv, input [15:0] spv,
             input [3:0] as, input [3:0] aw, input [15:0] pcv);
    begin
      @(negedge mclk);
      puc = p; inst_bw = bw; reg_dest_wr = dwr; reg_pc_call = call; reg_sp_wr = spwr;
      reg_sr_wr = dwr & (d == 2); reg_sr_clr = clr; reg_incr = inc;
      inst_dest = 16'h1 << d; inst_src = 16'h1 << s;
      reg_dest_val = dv; reg_sp_val = spv; alu_stat = as; alu_stat_wr = aw; pc = pcv;
      cycle;
    end
  endtask

  reg [15:0] rv;
  reg rp, rdwr, rspw, rinc, rclr, rsrw;
  initial begin
    puc = 1; inst_bw = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_wr = 0; reg_sr_wr = 0;
    reg_sr_clr = 0; reg_incr = 0; alu_stat = 0; alu_stat_wr = 0; inst_dest = 1; inst_src = 1;
    pc = 0; reg_dest_val = 0; reg_sp_val = 0;
    for (i = 0; i < 16; i = i + 1) m[i] = 0;
    setin(1,0,0,0,0,0,0,0, 0,0, 0,0, 0,0, 16'h1234);
    for (n = 1; n < 16; n = n + 1) begin
      setin(0,0,0,0,0,0,0,0, n,n, 16'h0,0, 0,0, 16'h0);
      if (reg_dest !== 16'h0 || reg_src !== 16'h0) $fatal(1, "FAIL: [REQ_RESET] reg %0d not zero", n);
    end
    for (n = 1; n < 16; n = n + 1) begin
      setin(0,0,1,0,0,0,0,0, n,n, 16'hABCD,0, 0,0, 16'h1111);
      setin(0,1,1,0,0,0,0,0, n,n, 16'h12F5,0, 0,0, 16'h1111);
      setin(0,0,0,0,0,0,0,1, 0,n, 16'h0,0, 0,0, 16'h1111);
      setin(0,1,0,0,0,0,0,1, 0,n, 16'h0,0, 0,0, 16'h1111);
      setin(0,0,1,0,0,0,0,0, n,n, 16'hFFFF,0, 0,0, 16'h1111);
      setin(0,0,0,0,0,0,0,1, 0,n, 16'h0,0, 0,0, 16'h1111);
      setin(0,1,1,0,0,0,0,0, n,n, 16'h00FF,0, 0,0, 16'h1111);
      setin(0,1,0,0,0,0,0,1, 0,n, 16'h0,0, 0,0, 16'h1111);
    end
    setin(1,0,1,0,0,0,0,0, 2,2, 16'hFFFF,0, 4'hF,4'hF, 16'h0);
    setin(0,0,0,0,1,0,0,0, 2,1, 0,16'h4321, 0,0, 0);
    setin(0,0,0,0,1,0,0,1, 2,1, 0,16'h4321, 0,0, 0);
    setin(0,0,1,0,1,0,0,0, 1,1, 16'h2222,16'h3333, 0,0, 0);
    setin(0,0,0,0,1,0,0,0, 1,1, 16'h2222,16'h5557, 0,0, 0);
    setin(0,0,0,1,0,0,0,0, 5,0, 16'h5555,0, 0,0, 0);
    setin(0,1,1,0,0,0,0,0, 0,0, 16'h55A5,0, 0,0, 0);
    // cpuoff set, then write 0 (immediate/registered behavior), then clear via sr_clr
    setin(0,0,1,0,0,0,0,0, 2,2, 16'hFFFF,0, 0,0, 0);
    setin(0,0,1,0,0,0,0,0, 2,2, 16'h0000,0, 0,0, 0);
    setin(0,0,1,0,0,0,0,0, 2,2, 16'h0010,0, 0,0, 0);
    setin(0,0,1,0,0,0,0,0, 2,2, 16'h0000,0, 0,0, 0);
    setin(0,0,0,0,0,0,0,0, 2,2, 16'hFFFF,0, 4'hA,4'hF, 0);
    setin(0,0,0,0,0,0,1,1, 0,5, 0,0, 0,0, 0);
    for (n = 0; n < 40000; n = n + 1) begin
      rv = $urandom;
      di = $urandom_range(0,15);
      si = $urandom_range(0,15);
      rp = ($urandom_range(0,49) == 0);
      rdwr = $urandom_range(0,1);
      rspw = ($urandom_range(0,2) == 0);
      rsrw = 0;
      rclr = ($urandom_range(0,9) == 0);
      rinc = $urandom_range(0,1);
      if (!rclr && (si == 0 || si == 2)) rinc = 0;
      setin(rp, $urandom_range(0,1), rdwr, ($urandom_range(0,7)==0), rspw, rsrw,
            rclr, rinc, di, si, rv, $urandom, $urandom, $urandom, $urandom);
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
