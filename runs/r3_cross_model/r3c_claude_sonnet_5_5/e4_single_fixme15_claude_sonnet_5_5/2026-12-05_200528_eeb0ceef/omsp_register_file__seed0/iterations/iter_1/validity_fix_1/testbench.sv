`timescale 1ns/1ps
module tb;
  reg mclk=0, puc=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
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

  reg [15:0] ex [0:15];
  reg known;
  integer i, n;

  function [15:0] pick(input integer sel);
    case (sel % 6)
      0: pick = 16'hFFFF;
      1: pick = 16'hFFFE;
      2: pick = 16'h00FF;
      default: pick = $random;
    endcase
  endfunction

  task fail(input [511:0] tag, input [15:0] got, input [15:0] exp);
    $fatal(1, "FAIL: %0s mismatch at iter %0d got=%h exp=%h exsr=%h dest=%h wr=%b srwr=%b srclr=%b bw=%b val=%h",
           tag, n, got, exp, ex[2], inst_dest, reg_dest_wr, reg_sr_wr, reg_sr_clr, inst_bw, reg_dest_val);
  endtask

  task step;
    reg [15:0] dv, sin, sv, nr [0:15], iv, op;
    reg wr2, wc, c, z, ng, v, ecpu;
    reg [4:0] nxt;
    integer k;
    begin
      dv = inst_bw ? {8'h00, reg_dest_val[7:0]} : reg_dest_val;
      sin = reg_sr_clr ? 16'h0004 : inst_src;
      ex[0] = pc;
      sv = 0;
      for (k=0;k<16;k=k+1) if (sin[k]) sv = sv | ex[k];
      op = inst_bw ? 16'd1 : 16'd2;
      iv = sv + op;
      wc  = inst_dest[2] & reg_dest_wr;
      wr2 = wc | reg_sr_wr;
      ecpu = ex[2][4] | (wr2 & dv[4]);
      #1;
      if (!puc && known) begin
        if (reg_src !== sv) fail("[REQ_SOURCE_READ] reg_src", reg_src, sv);
        sv = 0;
        for (k=0;k<16;k=k+1) if (inst_dest[k]) sv = sv | ex[k];
        if (reg_dest !== sv) fail("[REQ_DESTINATION_READ] reg_dest", reg_dest, sv);
        if (pc_sw !== dv) fail("[REQ_PC_SWITCH] pc_sw", pc_sw, dv);
        if (pc_sw_wr !== ((inst_dest[0] & reg_dest_wr) | reg_pc_call)) fail("[REQ_PC_SWITCH] pc_sw_wr", pc_sw_wr, (inst_dest[0] & reg_dest_wr) | reg_pc_call);
        if (cpuoff !== ecpu) fail("[REQ_STATUS_OUTPUTS] cpuoff", cpuoff, ecpu);
        if (gie !== ex[2][3]) fail("[REQ_STATUS_OUTPUTS] gie", gie, ex[2][3]);
        if (oscoff !== ex[2][5]) fail("[REQ_STATUS_OUTPUTS] oscoff", oscoff, ex[2][5]);
        if (scg1 !== ex[2][7]) fail("[REQ_STATUS_OUTPUTS] scg1", scg1, ex[2][7]);
        if (status !== {ex[2][8],ex[2][2],ex[2][1],ex[2][0]}) fail("[REQ_STATUS_OUTPUTS] status", status, {ex[2][8],ex[2][2],ex[2][1],ex[2][0]});
      end
      for (k=0;k<16;k=k+1) nr[k] = ex[k];
      if (puc) begin
        for (k=0;k<16;k=k+1) nr[k] = 0;
      end else begin
        for (k=3;k<16;k=k+1) begin
          if (inst_dest[k] & reg_dest_wr) nr[k] = dv;
          else if (sin[k] & reg_incr) nr[k] = iv;
        end
        if (inst_dest[1] & reg_dest_wr) nr[1] = dv & 16'hFFFE;
        else if (reg_sp_wr) nr[1] = reg_sp_val & 16'hFFFE;
        else if (sin[1] & reg_incr) nr[1] = iv & 16'hFFFE;
        c = alu_stat_wr[0] ? alu_stat[0] : wr2 ? dv[0] : ex[2][0];
        z = alu_stat_wr[1] ? alu_stat[1] : wr2 ? dv[1] : ex[2][1];
        ng = alu_stat_wr[2] ? alu_stat[2] : wr2 ? dv[2] : ex[2][2];
        v = alu_stat_wr[3] ? alu_stat[3] : wr2 ? dv[8] : ex[2][8];
        nxt = wr2 ? dv[7:3] : ex[2][7:3];
        nr[2] = reg_sr_clr ? 16'h0 : {7'b0, v, nxt, ng, z, c};
      end
      mclk = 1; #1;
      for (k=0;k<16;k=k+1) ex[k] = nr[k];
      mclk = 0;
      if (puc) known = 1;
      #3;
    end
  endtask

  task idle;
    begin
      puc=0; alu_stat_wr=0; reg_dest_wr=0; reg_pc_call=0; reg_sp_wr=0; reg_sr_wr=0;
      reg_sr_clr=0; reg_incr=0;
    end
  endtask

  initial begin
    n = 0;
    known = 0;
    for (i=0;i<16;i=i+1) ex[i]=0;
    idle; inst_dest=1; inst_src=1;
    puc=1; step; puc=0;
    for (i=1;i<16;i=i+1) begin
      inst_src = 16'h1<<i; inst_dest = 16'h1<<i; step;
      if (reg_src !== 16'h0) $fatal(1,"FAIL: [REQ_RESET] reg %0d not zero", i);
    end
    for (i=1;i<16;i=i+1) begin
      idle; inst_dest=16'h1<<i; inst_src=16'h1<<i;
      reg_dest_val=16'hA5C3; inst_bw=0; reg_dest_wr=1; step;
      reg_dest_wr=0; step;
      reg_dest_val=16'h12F7; inst_bw=1; reg_dest_wr=1; step;
      reg_dest_wr=0; reg_incr=1; inst_bw=0; step; inst_bw=1; step;
      reg_dest_val=16'hFFFF; inst_bw=0; reg_dest_wr=1; reg_incr=0; step;
      reg_dest_wr=0; reg_incr=1; step; step;
    end
    idle; inst_dest=16'h2; inst_src=16'h2; reg_sp_wr=1; reg_sp_val=16'h1235; step;
    reg_dest_wr=1; reg_dest_val=16'h4321; step;
    reg_dest_wr=0; reg_incr=1; step;
    for (n=0;n<30000;n=n+1) begin
      puc = ($urandom%60)==0;
      alu_stat = $urandom; alu_stat_wr = ($urandom%3==0) ? $urandom : 0;
      inst_bw = $urandom;
      inst_dest = 16'h1 << ($urandom%16);
      inst_src  = 16'h1 << ($urandom%16);
      pc = $urandom;
      reg_dest_val = pick($urandom%12);
      reg_sp_val = pick($urandom%12);
      reg_dest_wr = ($urandom%2);
      reg_pc_call = ($urandom%10)==0;
      reg_sp_wr = ($urandom%5)==0;
      reg_sr_wr = ($urandom%5)==0 && reg_dest_wr;
      reg_sr_clr = ($urandom%8)==0;
      reg_incr = ($urandom%5)<2;
      step;
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
