module tb_REQ_WISHBONE_WRITE;

    // Parameters for the DUT
    localparam DAY_MASK = 6'h3F;      // Mask for day (bits [5:0])
    localparam MONTH_MASK = 5'h1F;     // Mask for month (bits [12:8])
    localparam YEAR_MASK = 14'h3FFF;   // Mask for year (bits [29:16])
    
    // DUT signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [31:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;

    // Instantiate the DUT
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for DUT to stabilize
        @(posedge i_clk);

        // Test cases
        write_and_check(6'd15, 5'd3, 14'd2023); // Valid write
        write_and_check(6'd0, 5'd4, 14'd2024);  // Valid write with year update
        write_and_check(6'd31, 5'd2, 14'd2025); // Valid write with day update
        write_and_check(6'd0, 5'd0, 14'd0);     // All disabled
        write_and_check(6'd0, 5'd4, 14'd0);     // Month disabled
        write_and_check(6'd15, 5'd0, 14'd0);    // Day disabled
        write_and_check(6'd0, 5'd0, 14'd2026);   // Year disabled

        // Final check
        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end

    // Task to perform write and check
    task write_and_check(input logic [5:0] day, input logic [4:0] month, input logic [13:0] year);
        begin
            // Prepare write data
            i_wb_data = {year, month, day}; // Pack year, month, day into i_wb_data
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;

            // Assert write operation
            @(posedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;

            // Wait for acknowledgment
            @(posedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Write not acknowledged");
            end

            // Check the output data
            if (day != 6'hFF && o_wb_data[5:0] != day) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Day not updated correctly");
            end
            if (month != 5'h1F && o_wb_data[12:8] != month) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Month not updated correctly");
            end
            if (year != 14'h3FFF && o_wb_data[29:16] != year) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Year not updated correctly");
            end

            // Reset signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;

            // Wait for next clock cycle
            @(posedge i_clk);
        end
    endtask

endmodule
