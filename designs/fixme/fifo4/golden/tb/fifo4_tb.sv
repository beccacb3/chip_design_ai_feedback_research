`timescale 1ns/1ps

module fifo4_tb;

    reg        clk;
    reg        rst;
    reg        clr;
    reg  [7:0] din;
    reg        we;
    wire [7:0] dout;
    reg        re;
    wire       full;
    wire       empty;

    integer checks = 0;

    // Independent software reference model matching RTL storage & pointers.
    reg  [7:0] ref_mem [0:3];
    reg  [1:0] ref_wp;
    reg  [1:0] ref_rp;
    reg        ref_gb;
    reg        ref_full;
    reg        ref_empty;

    fifo4 #(.dw(8)) dut (
        .clk   (clk),
        .rst   (rst),
        .clr   (clr),
        .din   (din),
        .we    (we),
        .dout  (dout),
        .re    (re),
        .full  (full),
        .empty (empty)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_outputs;
        input check_data;
        begin
            ref_empty = (ref_wp == ref_rp) & !ref_gb;
            ref_full  = (ref_wp == ref_rp) &  ref_gb;
            if (empty !== ref_empty)
                $fatal(1, "FAIL: empty expected=%b actual=%b (wp=%0d rp=%0d gb=%b)",
                       ref_empty, empty, ref_wp, ref_rp, ref_gb);
            if (full !== ref_full)
                $fatal(1, "FAIL: full expected=%b actual=%b (wp=%0d rp=%0d gb=%b)",
                       ref_full, full, ref_wp, ref_rp, ref_gb);
            if (check_data && !ref_empty) begin
                if (dout !== ref_mem[ref_rp])
                    $fatal(1, "FAIL: dout expected=%h actual=%h (rp=%0d)",
                           ref_mem[ref_rp], dout, ref_rp);
            end
            checks = checks + 1;
        end
    endtask

    task tick;
        input       t_rst;
        input       t_clr;
        input       t_we;
        input       t_re;
        input [7:0] t_din;
        input       check_data;
        reg   [1:0] wp_next, rp_next;
        reg         gb_next;
        begin
            @(negedge clk);
            rst = t_rst;
            clr = t_clr;
            we  = t_we;
            re  = t_re;
            din = t_din;

            if (!t_rst) begin
                ref_wp = 2'h0;
                ref_rp = 2'h0;
            end

            @(posedge clk);
            // Compute synchronous next state from pre-edge state.
            wp_next = ref_wp;
            rp_next = ref_rp;
            gb_next = ref_gb;

            if (!t_rst) begin
                wp_next = 2'h0;
                rp_next = 2'h0;
                gb_next = 1'b0;
            end else if (t_clr) begin
                wp_next = 2'h0;
                rp_next = 2'h0;
                gb_next = 1'b0;
            end else begin
                if (t_we) begin
                    ref_mem[ref_wp] = t_din;
                    wp_next = ref_wp + 2'h1;
                end
                if (t_re) begin
                    rp_next = ref_rp + 2'h1;
                end
                if (((ref_wp + 2'h1) == ref_rp) && t_we)
                    gb_next = 1'b1;
                else if (t_re)
                    gb_next = 1'b0;
            end

            #2; // Allow RTL #1 nonblocking delays to settle.
            ref_wp = wp_next;
            ref_rp = rp_next;
            ref_gb = gb_next;
            check_outputs(check_data);
        end
    endtask

    integer i;

    initial begin
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = 8'h00;
        ref_wp = 2'h0;
        ref_rp = 2'h0;
        ref_gb = 1'b0;

        // Reset asserted with combinations of we and re.
        tick(1'b0, 1'b0, 1'b0, 1'b0, 8'h00, 1'b0);
        tick(1'b0, 1'b0, 1'b1, 1'b0, 8'hAA, 1'b0);
        tick(1'b0, 1'b0, 1'b0, 1'b1, 8'h55, 1'b0);
        tick(1'b1, 1'b0, 1'b0, 1'b0, 8'h00, 1'b0);

        // Fill all 4 slots (wp 0 -> 1 -> 2 -> 3 -> 0, full=1).
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'h11, 1'b1);
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'h22, 1'b1);
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'h33, 1'b1);
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'h44, 1'b1);
        if (!full || empty)
            $fatal(1, "FAIL: expected FIFO full after 4 writes");

        // Drain all 4 slots (rp 0 -> 1 -> 2 -> 3 -> 0, empty=1) and check order.
        tick(1'b1, 1'b0, 1'b0, 1'b1, 8'h00, 1'b1);
        tick(1'b1, 1'b0, 1'b0, 1'b1, 8'h00, 1'b1);
        tick(1'b1, 1'b0, 1'b0, 1'b1, 8'h00, 1'b1);
        tick(1'b1, 1'b0, 1'b0, 1'b1, 8'h00, 1'b1);
        if (!empty || full)
            $fatal(1, "FAIL: expected FIFO empty after 4 reads");

        // Exercise simultaneous read+write across wrap-around.
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hA0, 1'b1);
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hA1, 1'b1);
        for (i = 0; i < 8; i = i + 1)
            tick(1'b1, 1'b0, 1'b1, 1'b1, 8'hB0 + i[7:0], 1'b1);

        // Fill to full (gb == 1) and test clear with we and re.
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hC1, 1'b1);
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hC2, 1'b1);
        if (!full)
            $fatal(1, "FAIL: expected FIFO full before clr");
        // Clear when gb == 1 (gray_bit_cleared_on_clear + clear_asserted_with_we).
        tick(1'b1, 1'b1, 1'b1, 1'b0, 8'hFF, 1'b0);
        // Clear with re asserted.
        tick(1'b1, 1'b1, 1'b0, 1'b1, 8'h00, 1'b0);
        tick(1'b1, 1'b0, 1'b0, 1'b0, 8'h00, 1'b0);

        // Fill to full (gb == 1) and test reset when gb == 1 (gray_bit_cleared_on_reset).
        for (i = 0; i < 4; i = i + 1)
            tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hD0 + i[7:0], 1'b1);
        if (!full)
            $fatal(1, "FAIL: expected FIFO full before reset");
        tick(1'b0, 1'b0, 1'b0, 1'b0, 8'h00, 1'b0);
        tick(1'b1, 1'b0, 1'b0, 1'b0, 8'h00, 1'b0);

        // Exercise full-with-write-attempt and empty-with-read-attempt scenarios, then clear.
        for (i = 0; i < 4; i = i + 1)
            tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hE0 + i[7:0], 1'b1);
        tick(1'b1, 1'b0, 1'b1, 1'b0, 8'hEE, 1'b0); // full == 1 && we == 1
        tick(1'b1, 1'b1, 1'b0, 1'b0, 8'h00, 1'b0); // clear back to empty
        tick(1'b1, 1'b0, 1'b0, 1'b1, 8'h00, 1'b0); // empty == 1 && re == 1
        tick(1'b1, 1'b1, 1'b0, 1'b0, 8'h00, 1'b0); // clear back to clean state

        $display("PASS: fifo4 reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: fifo4 reference testbench");
    end

endmodule
