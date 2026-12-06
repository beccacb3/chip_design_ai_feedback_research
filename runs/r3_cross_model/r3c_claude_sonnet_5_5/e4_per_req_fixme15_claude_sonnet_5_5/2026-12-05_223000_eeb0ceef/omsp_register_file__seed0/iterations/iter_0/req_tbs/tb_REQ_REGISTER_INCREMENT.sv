module tb_REQ_REGISTER_INCREMENT;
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

  task test(input integer r, input bw, input [15:0] v);
    reg [15:0] exp, got, base;
    begin
      load(r, v);
      rd(r, base);
      if (r==1) begin
        if (base !== (v & 16'hFFFE)) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] r%0d load mismatch",r);
      end else if (base !== v) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] r%0d load mismatch",r);
      exp = base + (bw ? 16'd1 : 16'd2);
      if (r==1) exp = exp & 16'hFFFE;
      incr(r, bw);
      rd(r, got);
      if (got !== exp) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d v=%h exp=%h got=%h",r,bw,v,exp,got);
    end
  endtask

  integer r, b;
  reg [15:0] g, o;
  initial begin
    repeat(2) clk;
    puc=0; clk;
    for (r=1; r<16; r=r+1) if (r!=2)
      for (b=0; b<2; b=b+1) begin
        test(r, b, 16'h1234);
        test(r, b, 16'h00FF);
        test(r, b, 16'h4001);
      end
    // wraparound
    for (b=0; b<2; b=b+1) begin
      test(5, b, 16'hFFFF);
      test(5, b, 16'hFFFE);
      test(1, b, 16'hFFFE);
      test(1, b, 16'hFFFF);
    end
    // reg_sr_clr: r5 selected by inst_src must not increment
    load(5, 16'h0100);
    idle; inst_src=16'h0020; reg_sr_clr=1; reg_incr=1; clk; idle;
    rd(5, g);
    if (g !== 16'h0100) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] sr_clr incremented r5 instead of r2");
    // other registers unaffected
    load(6, 16'h0200);
    idle; inst_src=16'h0040; reg_sr_clr=1; reg_incr=1; inst_bw=0; clk; idle;
    rd(6, g);
    if (g !== 16'h0200) $fatal(1,"FAIL: [REQ_REGISTER_INCREMENT] sr_clr incremented r6");
    $display("PASS: [REQ_REGISTER_INCREMENT]");
    $finish;
  end
endmodule
