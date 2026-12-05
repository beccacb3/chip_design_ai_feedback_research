`timescale 1ns/1ps
module tb;
  reg mclk=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0, puc=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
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

  reg [15:0] m [0:15];
  integer i;

  function [15:0] vin(input bw, input [15:0] v);
    vin = bw ? {8'h00, v[7:0]} : v;
  endfunction

  function [15:0] selr(input [15:0] sel, input [15:0] pcv);
    integer k; reg [15:0] r;
    begin
      r = 0;
      for (k=0;k<16;k=k+1) if (sel[k]) r = r | ((k==0) ? pcv : m[k]);
      selr = r;
    end
  endfunction

  task check_comb;
    reg [15:0] sin, vi, e;
    reg r2wr;
    begin
      sin = reg_sr_clr ? 16'h0004 : inst_src;
      vi = vin(inst_bw, reg_dest_val);
      r2wr = (inst_dest[2] & reg_dest_wr) | reg_sr_wr;
      e = selr(sin, pc);
      if (reg_src !== e) $fatal(1, "FAIL: [REQ_SOURCE_READ] reg_src %h exp %h", reg_src, e);
      e = selr(inst_dest, pc);
      if (reg_dest !== e) $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest %h exp %h", reg_dest, e);
      if (pc_sw !== vi) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw %h exp %h", pc_sw, vi);
      if (pc_sw_wr !== ((inst_dest[0] & reg_dest_wr) | reg_pc_call))
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr wrong");
      if (status !== {m[2][8], m[2][2], m[2][1], m[2][0]})
        $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status %h", status);
      if (gie !== m[2][3]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie");
      if (oscoff !== m[2][5]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff");
      if (scg1 !== m[2][7]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1");
      if (!r2wr) begin
        if (cpuoff !== m[2][4]) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff stored bit mismatch");
      end else begin
        if (cpuoff !== m[2][4] && cpuoff !== vi[4])
          $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff during r2 write neither stored nor next");
      end
    end
  endtask

  task update_model;
    reg [15:0] sin, vi, n2;
    reg r2wr;
    integer k;
    begin
      sin = reg_sr_clr ? 16'h0004 : inst_src;
      vi = vin(inst_bw, reg_dest_val);
      r2wr = (inst_dest[2] & reg_dest_wr) | reg_sr_wr;
      if (puc) begin
        for (k=0;k<16;k=k+1) m[k]=0;
      end else begin
        for (k=3;k<16;k=k+1) begin
          if (inst_dest[k] & reg_dest_wr) m[k] = vi;
          else if (sin[k] & reg_incr) m[k] = m[k] + (inst_bw ? 16'd1 : 16'd2);
        end
        if (inst_dest[1] & reg_dest_wr) m[1] = vi & 16'hFFFE;
        else if (reg_sp_wr) m[1] = reg_sp_val & 16'hFFFE;
        else if (sin[1] & reg_incr) m[1] = (m[1] + (inst_bw ? 16'd1 : 16'd2)) & 16'hFFFE;
        n2 = m[2];
        if (r2wr) begin n2[7:3] = vi[7:3]; end
        if (alu_stat_wr[0]) n2[0] = alu_stat[0]; else if (r2wr) n2[0] = vi[0];
        if (alu_stat_wr[1]) n2[1] = alu_stat[1]; else if (r2wr) n2[1] = vi[1];
        if (alu_stat_wr[2]) n2[2] = alu_stat[2]; else if (r2wr) n2[2] = vi[2];
        if (alu_stat_wr[3]) n2[8] = alu_stat[3]; else if (r2wr) n2[8] = vi[8];
        if (reg_sr_clr) n2 = 0;
        m[2] = n2 & 16'h01FF;
      end
    end
  endtask

  task step;
    integer k;
    begin
      #1;
      // asynchronous puc: registers clear immediately
      if (puc) for (k=0;k<16;k=k+1) m[k]=0;
      check_comb;
      @(posedge mclk);
      update_model;
      #1;
      if (status !== {m[2][8], m[2][2], m[2][1], m[2][0]})
        $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status %h exp %h", status, {m[2][8], m[2][2], m[2][1], m[2][0]});
      @(negedge mclk);
    end
  endtask

  task idle;
    begin
      puc=0; reg_dest_wr=0; reg_pc_call=0; reg_sp_wr=0; reg_sr_wr=0; reg_sr_clr=0;
      reg_incr=0; alu_stat_wr=0; inst_dest=0; inst_src=0;
    end
  endtask

  task readall;
    integer k;
    begin
      idle;
      for (k=0;k<16;k=k+1) begin
        inst_src = 16'h1<<k; inst_dest = 16'h1<<((k+1)%16);
        step;
      end
    end
  endtask

  task wr(input integer k, input bw, input [15:0] v);
    begin
      idle; inst_bw=bw; inst_dest=16'h1<<k; reg_dest_val=v; reg_dest_wr=1; step; idle;
      inst_src=16'h1<<k; step;
    end
  endtask

  task inc(input integer k, input bw);
    begin
      idle; inst_bw=bw; inst_src=16'h1<<k; reg_incr=1; step; idle; inst_src=16'h1<<k; step;
    end
  endtask

  integer k, n;
  reg [15:0] rnd;
  initial begin
    for (k=0;k<16;k=k+1) m[k]=0;
    @(negedge mclk);
    idle; puc=1; step; idle;
    readall;
    for (k=1;k<16;k=k+1) if (m[k]!==0) $fatal(1,"FAIL: [REQ_RESET] model");

    for (k=1;k<16;k=k+1) begin
      wr(k,0,16'hA5C3 ^ k); wr(k,1,16'hBE71 + k); wr(k,0,16'h0001+k);
    end
    wr(1,0,16'h1235); wr(1,1,16'hFFFF);
    for (k=1;k<16;k=k+1) if (k!=2) begin
      wr(k,0,16'h0100+k); inc(k,0); inc(k,1);
      wr(k,0,16'hFFFF); inc(k,0); wr(k,0,16'hFFFF); inc(k,1);
    end
    idle; reg_sp_wr=1; reg_sp_val=16'h2345; step;
    idle; reg_sp_wr=1; reg_sp_val=16'h2346; reg_incr=1; inst_src=16'h2; step;
    idle; reg_sp_wr=1; reg_sp_val=16'h1000; reg_dest_wr=1; inst_dest=16'h2; reg_dest_val=16'h0222; step;
    idle; inst_src=16'h2; step;
    for (k=0;k<16;k=k+1) begin
      idle; alu_stat=k; alu_stat_wr=4'hF; step;
      idle; alu_stat=~k; alu_stat_wr=k; reg_sr_wr=1; reg_dest_val=16'h01FF ^ (k*7); step;
      idle; step;
    end
    for (k=0;k<4;k=k+1) begin
      idle; reg_dest_wr=1; inst_dest=16'h4; reg_dest_val = (k==0)?16'h0008:(k==1)?16'h0010:(k==2)?16'h0020:16'h0080; step;
      idle; step;
      idle; reg_dest_wr=1; inst_dest=16'h4; reg_dest_val=0; step;
      idle; step;
    end
    idle; reg_dest_wr=1; inst_dest=16'h4; reg_dest_val=16'h0000; alu_stat=4'hF; alu_stat_wr=4'h5; step;
    idle; step;
    idle; reg_dest_wr=1; inst_dest=16'h4; reg_dest_val=16'h01FF; step;
    idle; reg_sr_clr=1; reg_incr=1; inst_src=16'h0100; step;
    idle; readall;
    idle; reg_dest_wr=1; inst_dest=16'h1; inst_bw=0; reg_dest_val=16'h1234; pc=16'h4444; step;
    idle; reg_dest_wr=1; inst_dest=16'h1; inst_bw=1; reg_dest_val=16'h1234; step;
    idle; reg_pc_call=1; reg_dest_val=16'hBEEF; step;
    idle; reg_dest_wr=1; inst_dest=16'h8; reg_dest_val=16'h1234; step;
    idle; inst_src=16'h1; inst_dest=16'h1; pc=16'h9999; step;
    idle; puc=1; reg_dest_wr=1; inst_dest=16'h8; reg_dest_val=16'h5555; reg_sr_wr=1; step;
    idle; readall;

    // directed async reset: load values, then assert puc mid-cycle
    for (k=3;k<16;k=k+1) wr(k,0,16'h0034 + k);
    wr(1,0,16'h0040);
    idle; reg_sr_wr=1; reg_dest_val=16'h01FF; step;
    idle; puc=1; step;
    idle; readall;
    for (k=1;k<16;k=k+1) if (m[k]!==0) $fatal(1,"FAIL: [REQ_RESET] model after async puc");

    for (n=0;n<4000;n=n+1) begin
      idle;
      rnd = $random;
      puc = ($random % 64)==0;
      inst_bw = $random;
      inst_dest = 16'h1 << ($random & 15);
      inst_src = 16'h1 << ($random & 15);
      if (($random & 7)==0) inst_dest = 0;
      reg_dest_val = $random; reg_sp_val = $random; pc = $random;
      reg_dest_wr = $random; reg_sp_wr = $random; reg_incr = $random;
      reg_pc_call = ($random & 7)==0; reg_sr_wr = ($random & 7)==0;
      reg_sr_clr = ($random & 7)==0;
      alu_stat = $random; alu_stat_wr = $random;
      step;
    end
    readall;
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
