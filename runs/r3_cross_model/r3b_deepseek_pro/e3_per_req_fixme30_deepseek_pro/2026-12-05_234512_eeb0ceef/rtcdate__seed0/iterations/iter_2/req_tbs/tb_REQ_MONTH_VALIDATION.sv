module tb_REQ_MONTH_VALIDATION;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    wire         o_wb_stall;
    wire  [31:0] o_wb_data;

    // Instantiate DUT
    rtcdate dut (
        .i_clk      (i_clk),
        .i_ppd      (i_ppd),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data)
    );

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task: perform a Wishbone write to the date registers
    task automatic wb_write(input logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: read current date via Wishbone
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: set date via Wishbone and verify month field after one clock cycle
    task automatic set_and_check_month(input logic [7:0] month_val,
                                       input logic [7:0] expected_month);
        logic [31:0] read_data;
        logic [7:0]  actual_month;
        // Write a date with the given month, day=1, year=2024
        wb_write({16'd2024, month_val, 8'd1});
        // Wait one clock cycle for validation to take effect
        @(posedge i_clk);
        // Read back
        wb_read(read_data);
        // Extract month (bits [15:8])
        actual_month = read_data[15:8];
        if (actual_month !== expected_month) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month validation failed. Wrote month=%0d (0x%0h), expected month=%0d, got month=%0d (0x%0h)",
                   month_val, month_val, expected_month, actual_month, actual_month);
        end
    endtask

    // Initialize
    initial begin
        // Local variable for read operations
        logic [31:0] read_data;
        logic [7:0]  month_field;

        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for initial stabilization
        repeat(5) @(posedge i_clk);

        // Set a valid date: day=1, month=1, year=2024
        wb_write({16'd2024, 8'd1, 8'd1});
        @(posedge i_clk);

        // Test scenario 1: month_zero
        $display("Testing month_zero...");
        set_and_check_month(8'd0, 8'd1);

        // Test scenario 2: month_overflow (month > 12)
        $display("Testing month_overflow (13)...");
        set_and_check_month(8'd13, 8'd1);
        $display("Testing month_overflow (255)...");
        set_and_check_month(8'd255, 8'd1);

        // Test scenario 3: month_bcd_invalid (ones digit > 9)
        $display("Testing month_bcd_invalid (0x0A)...");
        set_and_check_month(8'h0A, 8'd1);
        $display("Testing month_bcd_invalid (0x1A)...");
        set_and_check_month(8'h1A, 8'd1);
        $display("Testing month_bcd_invalid (0x0F)...");
        set_and_check_month(8'h0F, 8'd1);
        $display("Testing month_bcd_invalid (0x1F)...");
        set_and_check_month(8'h1F, 8'd1);

        // Test scenario 4: month_bcd_invalid with tens digit valid but ones invalid
        $display("Testing month_bcd_invalid (0x0B)...");
        set_and_check_month(8'h0B, 8'd1);
        $display("Testing month_bcd_invalid (0x0C)...");
        set_and_check_month(8'h0C, 8'd1);
        $display("Testing month_bcd_invalid (0x0D)...");
        set_and_check_month(8'h0D, 8'd1);
        $display("Testing month_bcd_invalid (0x0E)...");
        set_and_check_month(8'h0E, 8'd1);

        // Test that valid months are not reset
        $display("Testing valid months...");
        set_and_check_month(8'd1, 8'd1);
        set_and_check_month(8'd2, 8'd2);
        set_and_check_month(8'd3, 8'd3);
        set_and_check_month(8'd4, 8'd4);
        set_and_check_month(8'd5, 8'd5);
        set_and_check_month(8'd6, 8'd6);
        set_and_check_month(8'd7, 8'd7);
        set_and_check_month(8'd8, 8'd8);
        set_and_check_month(8'd9, 8'd9);
        set_and_check_month(8'h10, 8'h10);
        set_and_check_month(8'h11, 8'h11);
        set_and_check_month(8'h12, 8'h12);

        // Test continuous validation: write invalid month, wait one cycle, read back
        $display("Testing continuous validation...");
        wb_write({16'd2024, 8'd0, 8'd1}); // month=0
        @(posedge i_clk);
        wb_read(read_data);
        month_field = read_data[15:8];
        if (month_field !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Continuous validation failed. Month not corrected to 1 after one clock cycle. Got month=%0d", month_field);
        end

        // Test continuous validation with month=13
        $display("Testing continuous validation with month=13...");
        wb_write({16'd2024, 8'd13, 8'd1}); // month=13
        @(posedge i_clk);
        wb_read(read_data);
        month_field = read_data[15:8];
        if (month_field !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Continuous validation failed for month=13. Month not corrected to 1. Got month=%0d", month_field);
        end

        // Test continuous validation with BCD invalid month
        $display("Testing continuous validation with BCD invalid month...");
        wb_write({16'd2024, 8'h1A, 8'd1}); // month=0x1A (BCD invalid)
        @(posedge i_clk);
        wb_read(read_data);
        month_field = read_data[15:8];
        if (month_field !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Continuous validation failed for BCD invalid month. Month not corrected to 1. Got month=%0d", month_field);
        end

        // Test that validation occurs on every clock cycle (not just after write)
        $display("Testing validation on every clock cycle...");
        // Write a valid month first
        wb_write({16'd2024, 8'd5, 8'd1});
        @(posedge i_clk);
        // Now write an invalid month via Wishbone
        wb_write({16'd2024, 8'd0, 8'd1});
        // Wait multiple clock cycles and verify it stays corrected
        repeat(3) @(posedge i_clk);
        wb_read(read_data);
        month_field = read_data[15:8];
        if (month_field !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month validation not maintained over multiple cycles. Got month=%0d", month_field);
        end

        // All tests passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
