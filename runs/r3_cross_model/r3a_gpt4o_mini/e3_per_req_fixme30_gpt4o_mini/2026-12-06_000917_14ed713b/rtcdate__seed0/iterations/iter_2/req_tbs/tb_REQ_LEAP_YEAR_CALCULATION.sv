module tb_REQ_LEAP_YEAR_CALCULATION;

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

    // Task to write to the DUT
    task write_date(input [31:0] date);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = date;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to read from the DUT
    task read_date(output [31:0] date);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
            date = o_wb_data; // Capture the output data
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Initialize to a known state
        write_date(32'h00000001); // Set day to 1
        write_date(32'h00000001); // Set month to January
        write_date(32'h000007E5); // Set year to 2021

        // Test cases for leap year calculation
        // Test non-leap year (2021)
        write_date(32'h00000021); // Set day to 21
        write_date(32'h00000001); // Set month to January
        write_date(32'h000007E5); // Set year to 2021
        i_ppd = 1; // Pulse for a day
        @(posedge i_clk);
        i_ppd = 0;
        read_date(i_wb_data); // Use a temporary variable to capture output
        if (i_wb_data != 32'h00000022) // Expect day to increment to 22
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Non-leap year increment failed");

        // Test leap year (2020)
        write_date(32'h00000029); // Set day to 29
        write_date(32'h00000002); // Set month to February
        write_date(32'h000007E4); // Set year to 2020
        i_ppd = 1; // Pulse for a day
        @(posedge i_clk);
        i_ppd = 0;
        read_date(i_wb_data); // Use a temporary variable to capture output
        if (i_wb_data != 32'h00000001) // Expect day to reset to 1 and month to increment
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Leap year increment failed");

        // Test century non-leap year (1900)
        write_date(32'h00000031); // Set day to 31
        write_date(32'h00000012); // Set month to December
        write_date(32'h000007BC); // Set year to 1900
        i_ppd = 1; // Pulse for a day
        @(posedge i_clk);
        i_ppd = 0;
        read_date(i_wb_data); // Use a temporary variable to capture output
        if (i_wb_data != 32'h00000001) // Expect day to reset to 1 and year to increment
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Century non-leap year increment failed");

        // Test century leap year (2000)
        write_date(32'h00000031); // Set day to 31
        write_date(32'h00000012); // Set month to December
        write_date(32'h000007D0); // Set year to 2000
        i_ppd = 1; // Pulse for a day
        @(posedge i_clk);
        i_ppd = 0;
        read_date(i_wb_data); // Use a temporary variable to capture output
        if (i_wb_data != 32'h00000001) // Expect day to reset to 1 and year to increment
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Century leap year increment failed");

        // All tests passed
        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end

endmodule
