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

  always #5 mclk = ~mclk;

  task cyc;
    begin @(negedge mclk); end
  endtask

  // Load a full word into register r via legal write paths
  task load(input integer r, input [15:0] v);
    begin
      inst_bw = 0;
      if (r == 1) begin
        reg_sp_val = v; reg_sp_wr = 1;
      end else begin
        inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 1;
      end
      cyc;
      reg_sp_wr = 0; reg_dest_wr = 0; inst_dest = 0;
    end
  endtask

  task rd(input integer r, output [15:0] v);
    begin
      inst_src = 16'h1 << r; reg_incr = 0; #1; v = reg_src;
    end
  endtask

  task t_inc(input integer r, input [15:0] v, input bwv);
    reg [15:0] base, got, expv, expv2, ld_exp;
    begin
      load(r, v);
      rd(r, base);
      ld_exp = v;
      if (r == 1) ld_exp[0] = 1'b0;
      if (base !== ld_exp)
        $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] load r%0d got %h exp %h", r, base, ld_exp);
      inst_bw = bwv; inst_src = 16'h1 << r; reg_incr = 1;
      cyc;
      reg_incr = 0;
      #1;
      got = reg_src;
      expv = base + (bwv ? 16'd1 : 16'd2);
      if (r == 1) begin
        expv[0] = 1'b0;
        // byte mode on SP: accept +1 then masked (spec) or +2 (SP/PC word step)
        expv2 = base + 16'd2;
        expv2[0] = 1'b0;
        if (bwv) begin
          if (got !== expv && got !== expv2)
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r1 byte base %h got %h exp %h", base, got, expv);
        end else if (got !== expv)
          $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r1 word base %h got %h exp %h", base, got, expv);
        if (got[0] !== 1'b0)
          $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r1 bit0 not masked, got %h", got);
      end else begin
        if (got !== expv)
          $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d base %h got %h exp %h", r, bwv, base, got, expv);
      end
    end
  endtask

  integer r, b;
  reg bwv;
  reg [15:0] t;
  initial begin
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    cyc;
    for (r = 1; r < 16; r = r + 1) begin
      if (r != 2) begin
        for (b = 0; b < 2; b = b + 1) begin
          bwv = (b == 1);
          t_inc(r, 16'h1230 + r*16'h0101, bwv);
          t_inc(r, 16'h00FF, bwv);
          t_inc(r, 16'hFFFF, bwv);   // wraparound
          t_inc(r, 16'hFFFE, bwv);
          t_inc(r, 16'h0000, bwv);
        end
      end
    end

    // sr_clr: inst_src_in forced to 16'h0004, so other selected registers must not increment
    for (b = 0; b < 2; b = b + 1) begin
      load(5, 16'h5555);
      inst_bw = (b == 1); inst_src = 16'h0020; reg_sr_clr = 1; reg_incr = 1;
      cyc;
      reg_sr_clr = 0; reg_incr = 0;
      rd(5, t);
      if (t !== 16'h5555)
        $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r5 changed under sr_clr, got %h", t);
      load(4, 16'h0100);
      inst_bw = (b == 1); inst_src = 16'h0010; reg_sr_clr = 1; reg_incr = 1;
      cyc;
      reg_sr_clr = 0; reg_incr = 0;
      rd(4, t);
      if (t !== 16'h0100)
        $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r4 changed under sr_clr, got %h", t);
    end

    // Sanity: without sr_clr the same increment works afterwards
    t_inc(5, 16'h5555, 1'b0);

    $display("PASS: [REQ_REGISTER_INCREMENT]");
    $finish;
  end
endmodule
