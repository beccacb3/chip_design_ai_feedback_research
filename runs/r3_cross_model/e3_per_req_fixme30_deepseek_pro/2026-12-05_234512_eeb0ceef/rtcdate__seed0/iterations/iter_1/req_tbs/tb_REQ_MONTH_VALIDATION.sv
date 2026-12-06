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

    // Task: apply a pulse-per-day (i_ppd) to increment the date
    task automatic pulse_ppd;
        @(negedge i_clk);
        i_ppd = 1'b1;
        @(negedge i_clk);
        i_ppd = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: set date via Wishbone and verify month field
    task automatic set_and_check_month(input logic [7:0] month_val,
                                       input logic [7:0] expected_month);
        logic [31:0] read_data;
        logic [7:0]  actual_month;
        // Write a date with the given month, day=1, year=2024
        wb_write({16'd2024, month_val, 8'd1});
        // Read back
        wb_read(read_data);
        // Extract month (bits [15:8])
        actual_month = read_data[15:8];
        if (actual_month !== expected_month) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month validation failed. Wrote month=%0d, expected month=%0d, got month=%0d",
                   month_val, expected_month, actual_month);
        end
    endtask

    // Initialize
    initial begin
        // Local variable for read operations
        logic [31:0] read_data;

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

        // Test scenario 1: month_zero
        $display("Testing month_zero...");
        set_and_check_month(8'd0, 8'd1);

        // Test scenario 2: month_overflow (month > 12)
        $display("Testing month_overflow (13)...");
        set_and_check_month(8'd13, 8'd1);
        $display("Testing month_overflow (255)...");
        set_and_check_month(8'd255, 8'd1);

        // Test scenario 3: month_bcd_invalid
        $display("Testing month_bcd_invalid (0x0A)...");
        set_and_check_month(8'h0A, 8'd1);
        $display("Testing month_bcd_invalid (0x1A)...");
        set_and_check_month(8'h1A, 8'd1);
        $display("Testing month_bcd_invalid (0x0F)...");
        set_and_check_month(8'h0F, 8'd1);
        $display("Testing month_bcd_invalid (0x1F)...");
        set_and_check_month(8'h1F, 8'd1);

        // Also test that valid months are not reset
        $display("Testing valid months...");
        set_and_check_month(8'd1, 8'd1);
        set_and_check_month(8'd2, 8'd2);
        set_and_check_month(8'd9, 8'd9);
        set_and_check_month(8'h10, 8'h10);
        set_and_check_month(8'h11, 8'h11);
        set_and_check_month(8'h12, 8'h12);

        // Test continuous validation: write invalid month, wait one cycle, read back
        $display("Testing continuous validation...");
        wb_write({16'd2024, 8'd0, 8'd1}); // month=0
        @(posedge i_clk);
        wb_read(read_data);
        if (read_data[15:8] !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Continuous validation failed. Month not corrected to 1 after one clock cycle.");
        end

        // Test that after a ppd, month increments correctly
        $display("Testing ppd month increment...");
        wb_write({16'd2024, 8'd1, 8'd31});
        pulse_ppd();
        wb_read(read_data);
        if (read_data[15:8] !== 8'd2) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month did not increment correctly after ppd.");
        end

        // All tests passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
