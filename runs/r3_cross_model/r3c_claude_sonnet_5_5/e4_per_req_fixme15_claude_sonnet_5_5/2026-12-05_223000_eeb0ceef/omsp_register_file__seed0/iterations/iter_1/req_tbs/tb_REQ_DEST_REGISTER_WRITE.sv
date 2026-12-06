module tb_REQ_DEST_REGISTER_WRITE;
  reg mclk=0, puc=0, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=16'h1234, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;
  reg [15:0] model [0:15];
  integer i, k, b;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task rd(input integer r, output [15:0] v);
    begin
      inst_src = 16'h1 << r; inst_dest = 16'h1 << r;
      #1;
      v = reg_src;
      if (reg_dest !== reg_src)
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_dest != reg_src r%0d", r);
    end
  endtask

  task chk_all;
    reg [15:0] v;
    integer j;
    begin
      for (j=3; j<16; j=j+1) begin
        rd(j, v);
        if (v !== model[j])
          $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r%0d got %h exp %h", j, v, model[j]);
      end
      rd(1, v);
      if (v !== model[1])
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r1 got %h exp %h", v, model[1]);
    end
  endtask

  task wr(input integer r, input bw, input [15:0] val, input en);
    reg [15:0] v, e;
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << r; inst_src = 16'h1 << r;
      inst_bw = bw; reg_dest_val = val; reg_dest_wr = en;
      @(negedge mclk);
      reg_dest_wr = 0;
      if (en) begin
        e = bw ? (val & 16'h00FF) : val;
        if (r == 1) e = e & 16'hFFFE;
        model[r] = e;
      end
      rd(r, v);
      if (v !== model[r])
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r%0d bw=%0d en=%0d val=%h got %h exp %h", r, bw, en, val, v, model[r]);
      chk_all;
    end
  endtask

  initial begin
    puc = 1;
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    for (i=0; i<16; i=i+1) model[i] = 0;
    @(negedge mclk);
    chk_all;
    for (k=0; k<16; k=k+1) begin
      i = (k==0) ? 1 : (k+2 > 15 ? 0 : k+2);
      if (k==0) i = 1;
      else if (k==1) i = 3;
      else i = k+2;
      if (i <= 15) begin
        for (b=0; b<2; b=b+1) begin
          wr(i, b, 16'hA5C3 ^ (i*16'h0111), 1);
          wr(i, b, 16'hFFFF, 1);
          wr(i, b, 16'h8001, 1);
          wr(i, b, 16'h1234, 0);
        end
      end
    end
    // r1 odd cases
    wr(1, 0, 16'h0001, 1);
    wr(1, 0, 16'hFFFF, 1);
    wr(1, 0, 16'h1235, 1);
    wr(1, 1, 16'hABFF, 1);
    wr(1, 1, 16'h12FD, 1);
    // byte with nonzero upper byte across registers
    for (i=3; i<16; i=i+1) wr(i, 1, 16'hDE00 | i | 16'h0080, 1);
    $display("PASS: [REQ_DEST_REGISTER_WRITE]");
    $finish;
  end
endmodule
