module tb_REQ_REGISTER_INCREMENT;
  reg mclk=0, puc=1, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task load(input integer r, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw=0; inst_dest=16'h1<<r; reg_dest_val=v; reg_dest_wr=1;
      @(negedge mclk);
      reg_dest_wr=0; inst_dest=0;
    end
  endtask

  task rd(input integer r, output [15:0] v);
    begin
      inst_src=16'h1<<r; reg_incr=0; reg_sr_clr=0;
      #1; v=reg_src;
    end
  endtask

  task incr(input integer r, input bw);
    begin
      @(negedge mclk);
      inst_bw=bw; inst_src=16'h1<<r; reg_incr=1;
      @(negedge mclk);
      reg_incr=0;
    end
  endtask

  task test(input integer r, input bw, input [15:0] init);
    reg [15:0] exp, got, st;
    begin
      load(r, init);
      rd(r, st);
      exp = st + (bw ? 16'd1 : 16'd2);
      if (r==1) exp = exp & 16'hFFFE;
      incr(r, bw);
      rd(r, got);
      if (got !== exp)
        $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d init=%h start=%h exp=%h got=%h", r, bw, init, st, exp, got);
    end
  endtask

  integer r, k;
  reg [15:0] a, b, c;
  reg [15:0] vals [0:2];

  initial begin
    vals[0]=16'h0100; vals[1]=16'h1233; vals[2]=16'hFFFE;
    @(negedge mclk); @(negedge mclk); puc=0;
    for (r=1; r<16; r=r+1) begin
      if (r!=2) begin
        for (k=0; k<3; k=k+1) begin
          test(r, 0, vals[k]);
          test(r, 1, vals[k]);
        end
        // wraparound
        test(r, 0, 16'hFFFE);
        test(r, 1, 16'hFFFF);
        test(r, 0, 16'hFFFF);
      end
    end
    // sr_clr: increment targets r2 (inst_src_in=4), not inst_src
    load(5, 16'h0200);
    load(6, 16'h0300);
    rd(5, a);
    @(negedge mclk);
    inst_bw=0; inst_src=16'h1<<5; reg_incr=1; reg_sr_clr=1;
    @(negedge mclk);
    reg_incr=0; reg_sr_clr=0;
    rd(5, b);
    if (b !== a)
      $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r5 incremented despite reg_sr_clr");
    rd(6, c);
    if (c !== 16'h0300)
      $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r6 changed unexpectedly");
    $display("PASS: [REQ_REGISTER_INCREMENT]");
    $finish;
  end
endmodule
