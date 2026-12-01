`timescale 1ns/1ps

module vga_controller_tb;

    reg        reset_n;
    reg        clk_50;
    reg  [2:0] pixel;
    reg  [2:0] read_data;
    reg  [8:0] SW;

    wire [3:0]  VGA_R;
    wire [3:0]  VGA_G;
    wire [3:0]  VGA_B;
    wire [9:0]  LEDR;
    wire        VGA_VS;
    wire        VGA_HS;
    wire [10:0] read_addr;

    integer checks = 0;

    // Lightweight reference state (avoids per-pixel division overhead).
    reg        ref_clk25;
    reg  [9:0] ref_hc;
    reg  [9:0] ref_vc;
    reg        ref_vsenable;
    reg        ref_hs;
    reg        ref_vs;
    reg  [3:0] ref_r;
    reg  [3:0] ref_g;
    reg  [3:0] ref_b;

    reg  [9:0] next_hc, next_vc;
    reg        next_vsenable, next_hs, next_vs;
    reg  [3:0] next_r, next_g, next_b;
    reg        vidon_ref;
    reg [11:0] vid_data_ref;
    reg [10:0] exp_read_addr;

    integer hs_low_count = 0;
    integer vs_low_count = 0;
    integer cyc;

    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .pixel     (pixel),
        .read_data (read_data),
        .SW        (SW),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    initial begin
        reset_n      = 1'b0;
        clk_50       = 1'b0;
        pixel        = 3'b000;
        read_data    = 3'b000;
        SW           = 9'b000000000;
        ref_clk25    = 1'b0;
        ref_hc       = 10'd0;
        ref_vc       = 10'd0;
        ref_vsenable = 1'b0;
        ref_hs       = 1'b1;
        ref_vs       = 1'b1;
        ref_r        = 4'h0;
        ref_g        = 4'h0;
        ref_b        = 4'h0;

        // Verify reset state and LEDR mirroring (SW = 0 and SW != 0).
        #5;
        if (LEDR !== 10'b0_000000000 || VGA_HS !== 1'b1 || VGA_VS !== 1'b1)
            $fatal(1, "FAIL: reset state mismatch LEDR=%b HS=%b VS=%b", LEDR, VGA_HS, VGA_VS);
        SW = 9'b101010101;
        #2;
        if (LEDR !== 10'b0_101010101)
            $fatal(1, "FAIL: LEDR reset switch mirror mismatch %b", LEDR);
        SW = 9'b000000000;
        #2;

        // Release reset and simulate 1 full VGA frame + 1 extra line (526 * 801 = 421,326 clk_25 cycles).
        reset_n = 1'b1;
        #1;
        if (LEDR !== 10'b1_000000000)
            $fatal(1, "FAIL: LEDR active mismatch %b", LEDR);

        for (cyc = 0; cyc < 421400; cyc = cyc + 1) begin
            // 1st clk_50 edge: clk_25 rises (0 -> 1).
            clk_50 = 1'b1;
            #1;
            clk_50 = 1'b0;

            // Compute expected next state for this posedge of clk_25.
            vidon_ref    = (ref_hc < 640 && ref_vc < 480);
            vid_data_ref = (ref_hc < 400 && ref_vc < 480) ? 12'd10 : 12'b101010101010;

            if (ref_hc < 640) begin
                next_hc = ref_hc + 10'd1; next_vsenable = 1'b0; next_hs = 1'b1;
            end else if (ref_hc < 656) begin
                next_hc = ref_hc + 10'd1; next_vsenable = 1'b0; next_hs = 1'b1;
            end else if (ref_hc < 752) begin
                next_hc = ref_hc + 10'd1; next_vsenable = 1'b0; next_hs = 1'b0;
            end else if (ref_hc < 800) begin
                next_hc = ref_hc + 10'd1; next_vsenable = 1'b0; next_hs = 1'b1;
            end else begin
                next_hc = 10'd0; next_vsenable = 1'b1; next_hs = 1'b1;
            end

            next_vc = ref_vsenable ? (ref_vc + 10'd1) : ref_vc;
            if (ref_vc < 491)
                next_vs = 1'b1;
            else if (ref_vc < 493)
                next_vs = 1'b0;
            else if (ref_vc < 524)
                next_vs = 1'b1;
            else begin
                next_vc = 10'd0;
                next_vs = 1'b1;
            end

            if (vidon_ref && ref_hc < 480 && ref_vc < 400) begin
                next_r = vid_data_ref[3:0];
                next_g = vid_data_ref[7:4];
                next_b = vid_data_ref[11:8];
            end else begin
                next_r = 4'h0;
                next_g = 4'h0;
                next_b = 4'h0;
            end

            ref_hc       = next_hc;
            ref_vsenable = next_vsenable;
            ref_hs       = next_hs;
            ref_vc       = next_vc;
            ref_vs       = next_vs;
            ref_r        = next_r;
            ref_g        = next_g;
            ref_b        = next_b;

            #1;
            if (VGA_HS !== ref_hs)
                $fatal(1, "FAIL: VGA_HS expected=%b actual=%b (hc=%0d vc=%0d)", ref_hs, VGA_HS, ref_hc, ref_vc);
            if (VGA_VS !== ref_vs)
                $fatal(1, "FAIL: VGA_VS expected=%b actual=%b (hc=%0d vc=%0d)", ref_vs, VGA_VS, ref_hc, ref_vc);
            if (VGA_R !== ref_r || VGA_G !== ref_g || VGA_B !== ref_b)
                $fatal(1, "FAIL: RGB expected=%h%h%h actual=%h%h%h (hc=%0d vc=%0d)",
                       ref_r, ref_g, ref_b, VGA_R, VGA_G, VGA_B, ref_hc, ref_vc);

            // Spot-check read_addr across visible and non-visible boundaries.
            if (ref_hc == 0 || ref_hc == 100 || ref_hc == 399 || ref_hc == 400 || ref_hc == 640) begin
                exp_read_addr = (ref_hc < 400 && ref_vc < 480) ? ((ref_hc / 10) + (ref_vc / 10) * 48) : 11'd0;
                if (read_addr !== exp_read_addr)
                    $fatal(1, "FAIL: read_addr expected=%0d actual=%0d (hc=%0d vc=%0d)",
                           exp_read_addr, read_addr, ref_hc, ref_vc);
            end

            if (VGA_HS == 1'b0) hs_low_count = hs_low_count + 1;
            if (VGA_VS == 1'b0) vs_low_count = vs_low_count + 1;
            checks = checks + 1;

            // 2nd clk_50 edge: clk_25 falls (1 -> 0).
            clk_50 = 1'b1;
            #1;
            clk_50 = 1'b0;
            #1;
        end

        if (hs_low_count == 0)
            $fatal(1, "FAIL: VGA_HS never pulsed low");
        if (vs_low_count == 0)
            $fatal(1, "FAIL: VGA_VS never pulsed low");

        $display("PASS: vga_controller reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #5000000;
        $fatal(1, "TIMEOUT: vga_controller reference testbench");
    end

endmodule
