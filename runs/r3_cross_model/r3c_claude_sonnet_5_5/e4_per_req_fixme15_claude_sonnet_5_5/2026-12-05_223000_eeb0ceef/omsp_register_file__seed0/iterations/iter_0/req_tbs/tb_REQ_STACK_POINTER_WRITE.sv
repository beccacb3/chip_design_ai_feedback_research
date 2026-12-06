module tb_REQ_STACK_POINTER_WRITE;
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
        $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %0s: src=%h dest=%h exp=%h", name, reg_src, reg_dest, exp_sp);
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
    $finish;
  end
endmodule
