`timescale 1ns/1ps

module a25_wishbone_buf_tb;

    reg          i_clk;
    reg          i_req;
    reg          i_write;
    reg  [127:0] i_wdata;
    reg  [15:0]  i_be;
    reg  [31:0]  i_addr;
    wire [127:0] o_rdata;
    wire         o_ack;
    wire         o_valid;
    reg          i_accepted;
    wire         o_write;
    wire [127:0] o_wdata;
    wire [15:0]  o_be;
    wire [31:0]  o_addr;
    reg  [127:0] i_rdata;
    reg          i_rdata_valid;

    integer checks = 0;

    // Independent reference model of the 2-entry Wishbone write/read buffer.
    reg  [1:0]   r_used;
    reg  [127:0] r_wdata [0:1];
    reg  [31:0]  r_addr  [0:1];
    reg  [15:0]  r_be    [0:1];
    reg          r_write [0:1];
    reg          r_wp;
    reg          r_rp;
    reg          r_busy_rd;
    reg          r_wait_rd;
    reg          r_ack_owed;

    a25_wishbone_buf dut (
        .i_clk         (i_clk),
        .i_req         (i_req),
        .i_write       (i_write),
        .i_wdata       (i_wdata),
        .i_be          (i_be),
        .i_addr        (i_addr),
        .o_rdata       (o_rdata),
        .o_ack         (o_ack),
        .o_valid       (o_valid),
        .i_accepted    (i_accepted),
        .o_write       (o_write),
        .o_wdata       (o_wdata),
        .o_be          (o_be),
        .o_addr        (o_addr),
        .i_rdata       (i_rdata),
        .i_rdata_valid (i_rdata_valid)
    );

    initial i_clk = 1'b0;
    always #5 i_clk = ~i_clk;

    task drive_and_step;
        input         req_i;
        input         wr_i;
        input [127:0] wdata_i;
        input [15:0]  be_i;
        input [31:0]  addr_i;
        input         acc_i;
        input [127:0] rdata_i;
        input         rval_i;

        reg           exp_in_wreq;
        reg           exp_valid;
        reg           exp_write;
        reg   [127:0] exp_wdata;
        reg   [15:0]  exp_be;
        reg   [31:0]  exp_addr;
        reg           exp_push;
        reg           exp_pop;
        reg           exp_ack;
        begin
            @(negedge i_clk);
            i_req         = req_i;
            i_write       = wr_i;
            i_wdata       = wdata_i;
            i_be          = be_i;
            i_addr        = addr_i;
            i_accepted    = acc_i;
            i_rdata       = rdata_i;
            i_rdata_valid = rval_i;

            #1;
            // Combinational output check before posedge.
            exp_in_wreq = req_i && wr_i;
            exp_valid   = ((r_used != 2'd0) || req_i) && !r_wait_rd;
            exp_wdata   = (r_used != 2'd0) ? r_wdata[r_rp] : wdata_i;
            exp_write   = (r_used != 2'd0) ? r_write[r_rp] : wr_i;
            exp_addr    = (r_used != 2'd0) ? r_addr[r_rp]  : addr_i;
            exp_be      = (r_used != 2'd0) ? r_be[r_rp]    : (wr_i ? be_i : 16'hffff);
            exp_push    = req_i && !r_busy_rd && ((r_used == 2'd1) || ((r_used == 2'd0) && !acc_i));
            exp_pop     = exp_valid && acc_i && (r_used != 2'd0);
            exp_ack     = (exp_in_wreq ? (r_used == 2'd0) : rval_i) || (r_ack_owed && exp_pop);

            if (o_valid !== exp_valid)
                $fatal(1, "FAIL: o_valid expected=%b actual=%b", exp_valid, o_valid);
            if (o_ack !== exp_ack)
                $fatal(1, "FAIL: o_ack expected=%b actual=%b", exp_ack, o_ack);
            if (o_write !== exp_write)
                $fatal(1, "FAIL: o_write expected=%b actual=%b", exp_write, o_write);
            if (o_addr !== exp_addr)
                $fatal(1, "FAIL: o_addr expected=%h actual=%h", exp_addr, o_addr);
            if (o_wdata !== exp_wdata)
                $fatal(1, "FAIL: o_wdata expected=%h actual=%h", exp_wdata, o_wdata);
            if (o_be !== exp_be)
                $fatal(1, "FAIL: o_be expected=%h actual=%h", exp_be, o_be);
            if (o_rdata !== rdata_i)
                $fatal(1, "FAIL: o_rdata expected=%h actual=%h", rdata_i, o_rdata);

            @(posedge i_clk);
            // Update reference sequential state.
            if (exp_push) begin
                r_wdata[r_wp] = wdata_i;
                r_addr[r_wp]  = addr_i;
                r_be[r_wp]    = wr_i ? be_i : 16'hffff;
                r_write[r_wp] = wr_i;
                r_wp          = !r_wp;
            end
            if (exp_pop)
                r_rp = !r_rp;

            if (exp_push && exp_pop)
                r_used = r_used;
            else if (exp_push)
                r_used = r_used + 2'd1;
            else if (exp_pop)
                r_used = r_used - 2'd1;

            if (exp_push && exp_in_wreq && !exp_ack)
                r_ack_owed = 1'b1;
            else if (!req_i && exp_ack)
                r_ack_owed = 1'b0;

            if (exp_valid && !exp_write)
                r_busy_rd = 1'b1;
            else if (rval_i)
                r_busy_rd = 1'b0;

            if (exp_valid && !exp_write && acc_i)
                r_wait_rd = 1'b1;
            else if (rval_i)
                r_wait_rd = 1'b0;

            checks = checks + 1;
        end
    endtask

    initial begin
        i_req         = 1'b0;
        i_write       = 1'b0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 1'b0;
        i_rdata       = 128'h0;
        i_rdata_valid = 1'b0;

        r_used        = 2'd0;
        r_wp          = 1'b0;
        r_rp          = 1'b0;
        r_busy_rd     = 1'b0;
        r_wait_rd     = 1'b0;
        r_ack_owed    = 1'b0;
        r_wdata[0]    = 128'h0;
        r_wdata[1]    = 128'h0;
        r_addr[0]     = 32'h0;
        r_addr[1]     = 32'h0;
        r_be[0]       = 16'h0;
        r_be[1]       = 16'h0;
        r_write[0]    = 1'b0;
        r_write[1]    = 1'b0;

        // 1. Direct write (buffer empty, immediately accepted).
        drive_and_step(1'b1, 1'b1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'h0000_1000, 1'b1, 128'h0, 1'b0);

        // 2. Push write #1 into empty buffer (not accepted -> wbuf_used_r = 1).
        drive_and_step(1'b1, 1'b1, 128'hAAAA_BBBB_CCCC_DDDD_0001_0002_0003_0004, 16'hFF00, 32'h0000_2000, 1'b0, 128'h0, 1'b0);

        // 3. Push write #2 into 1-entry buffer (not accepted -> wbuf_used_r = 2, ack_owed_r = 1).
        drive_and_step(1'b1, 1'b1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h0000_2010, 1'b0, 128'h0, 1'b0);

        // 4. Write attempt when buffer is full (wbuf_used_r == 2).
        drive_and_step(1'b1, 1'b1, 128'hFFFF_0000_FFFF_0000_FFFF_0000_FFFF_0000, 16'hFFFF, 32'h0000_2020, 1'b0, 128'h0, 1'b0);

        // 5. Pop write #1 with i_req=0 (wbuf_used_r 2 -> 1, satisfies ack_owed_r).
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0, 32'h0, 1'b1, 128'h0, 1'b0);

        // 6. Simultaneous push + pop while wbuf_used_r == 1.
        drive_and_step(1'b1, 1'b1, 128'h0102_0304_0506_0708_090A_0B0C_0D0E_0F10, 16'h5555, 32'h0000_2030, 1'b1, 128'h0, 1'b0);

        // 7. Pop remaining buffered write (wbuf_used_r 1 -> 0, clears ack_owed_r).
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0, 32'h0, 1'b1, 128'h0, 1'b0);

        // 8. Direct read (buffer empty, immediately accepted) + zero read data return.
        drive_and_step(1'b1, 1'b0, 128'h0, 16'h000F, 32'h0000_3000, 1'b1, 128'h0, 1'b0);
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0,    32'h0,         1'b0, 128'h0, 1'b1);

        // 9. Buffered read + valid_suppressed_waiting_rdata:
        //    Push write into slot 0, then push read into slot 1, pop write, then pop read while pushing a write!
        drive_and_step(1'b1, 1'b1, 128'h1122_3344_5566_7788_99AA_BBCC_DDEE_FF00, 16'h0F0F, 32'h0000_4000, 1'b0, 128'h0, 1'b0);
        drive_and_step(1'b1, 1'b0, 128'h0, 16'h0000, 32'h0000_4010, 1'b0, 128'h0, 1'b0); // buffered read -> wbuf_used_r = 2
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0,    32'h0,         1'b1, 128'h0, 1'b0); // pop write -> wbuf_used_r = 1 (read at head)
        // Simultaneous pop of read + push of new write -> wbuf_used_r stays 1 AND wait_rdata_valid_r becomes 1!
        drive_and_step(1'b1, 1'b1, 128'h9988_7766_5544_3322_1100_FFEE_DDCC_BBAA, 16'hF0F0, 32'h0000_4020, 1'b1, 128'h0, 1'b0);
        // Observe valid_suppressed_waiting_rdata (wbuf_used_r == 1 && wait_rdata_valid_r == 1 -> o_valid == 0).
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0, 32'h0, 1'b0, 128'h0, 1'b0);
        // Return non-zero read data -> clears busy_reading_r and wait_rdata_valid_r.
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0, 32'h0, 1'b0, 128'hCAFE_0001_0002_0003_0004_0005_0006_0007, 1'b1);
        // Drain final buffered write.
        drive_and_step(1'b0, 1'b0, 128'h0, 16'h0, 32'h0, 1'b1, 128'h0, 1'b0);

        $display("PASS: a25_wishbone_buf reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: a25_wishbone_buf reference testbench");
    end

endmodule
