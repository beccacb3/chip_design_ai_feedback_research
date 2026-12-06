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
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),
    .alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),
    .inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),.reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk=~mclk;

  task automatic cyc; begin @(negedge mclk); end endtask

  task automatic load(input integer r, input [15:0] v);
    begin
      if (r==1) begin reg_sp_val=v; reg_sp_wr=1; end
      else begin inst_dest=16'h1<<r; reg_dest_val=v; inst_bw=0; reg_dest_wr=1; end
      cyc;
      reg_sp_wr=0; reg_dest_wr=0; inst_dest=0;
    end
  endtask

  task automatic rd(input integer r, output [15:0] v);
    begin inst_src=16'h1<<r; reg_incr=0; #1; v=reg_src; end
  endtask

  task automatic t_inc(input integer r, input [15:0] v, input bw);
    reg [15:0] exp, got, base;
    begin
      load(r, v);
      rd(r, base);
      if (r!=3 && base !== (r==1 ? {v[15:1],1'b0} : v))
        $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] load r%0d got %h exp %h", r, base, v);
      inst_bw=bw; inst_src=16'h1<<r; reg_incr=1;
      cyc;
      reg_incr=0;
      #1;
      got=reg_src;
      if (r==3) begin
        if (base===v) begin
          exp = v + (bw?1:2);
          if (got!==exp) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r3 got %h exp %h", got, exp);
        end
      end else begin
        exp = base + (bw?1:2);
        if (r==1) exp[0]=1'b0;
        if (got!==exp)
          $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d base %h got %h exp %h", r, bw, base, got, exp);
      end
    end
  endtask

  integer r, b;
  reg [15:0] t;
  initial begin
    @(negedge mclk); @(negedge mclk);
    puc=0;
    cyc;
    for (r=1;r<16;r=r+1) begin
      if (r==2) continue;
      for (b=0;b<2;b=b+1) begin
        t_inc(r, 16'h1230 + r*16'h0101, b[0]);
        t_inc(r, 16'h00FF, b[0]);
        // wraparound
        t_inc(r, 16'hFFFF, b[0]);
        t_inc(r, 16'hFFFE, b[0]);
      end
    end
    // increment with sr_clr: inst_src_in forced to r2; r5 must not change
    load(5, 16'h5555);
    inst_src=16'h0020; inst_bw=0; reg_sr_clr=1; reg_incr=1;
    cyc;
    reg_sr_clr=0; reg_incr=0;
    rd(5, t);
    if (t!==16'h5555) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r5 changed under sr_clr, got %h", t);
    // r4 selected by inst_src with sr_clr is also overridden
    load(4, 16'h0100);
    inst_src=16'h0010; reg_sr_clr=1; reg_incr=1;
    cyc;
    reg_sr_clr=0; reg_incr=0;
    rd(4, t);
    if (t!==16'h0100) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r4 changed under sr_clr, got %h", t);
    $display("PASS: [REQ_REGISTER_INCREMENT]");
    $finish;
  end
endmodule
