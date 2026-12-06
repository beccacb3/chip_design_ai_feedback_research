module tb_REQ_WISHBONE_READ;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023;
    localparam INITIAL_MONTH = 1;
    localparam INITIAL_DAY = 1;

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
        forever #(CLK_PERIOD / 2) i_clk = ~i_clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for a few clock cycles
        #(CLK_PERIOD * 2);

        // Set initial date using Wishbone write
        write_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Perform read operation
        read_date();

        // Check acknowledgment
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Acknowledgment not asserted.");
        end

        // Check stall signal after acknowledgment
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal should be deasserted.");
        end

        // Wait for output data to settle
        #(CLK_PERIOD);

        // Check the output data format
        check_output_data(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // If all checks pass
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end

    // Task to write date to the DUT
    task write_date(input int year, input int month, input int day);
        begin
            // Prepare the data in the expected format
            i_wb_data = {2'b0, year[15:0], 3'b0, month[3:0], 2'b0, day[3:0]};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation

            // Wait for a clock cycle
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0; // Reset write enable
            #(CLK_PERIOD);
        end
    endtask

    // Task to read date from the DUT
    task read_date();
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0; // Read operation

            // Wait for a clock cycle
            #(CLK_PERIOD);

            // Wait for acknowledgment to be asserted
            wait(o_wb_ack);
            
            i_wb_cyc = 0;
            i_wb_stb = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to check the output data
    task check_output_data(input int year, input int month, input int day);
        reg [31:0] expected_data;
        begin
            expected_data = {2'b0, year[15:0], 3'b0, month[3:0], 2'b0, day[3:0]};
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Output data mismatch. Expected: %h, Got: %h", expected_data, o_wb_data);
            end
        end
    endtask

endmodule
