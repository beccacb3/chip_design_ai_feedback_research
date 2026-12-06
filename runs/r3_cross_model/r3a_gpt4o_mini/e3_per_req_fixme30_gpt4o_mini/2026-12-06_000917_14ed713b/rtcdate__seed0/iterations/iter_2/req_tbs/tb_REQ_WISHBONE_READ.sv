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

    // Task to wait for acknowledgment
    task wait_for_ack;
        begin
            wait(o_wb_ack);
            #(CLK_PERIOD); // Allow time for the DUT to settle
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

        // Wait for a few clock cycles
        #(CLK_PERIOD * 2);

        // Set initial date using Wishbone write
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {2'b0, INITIAL_YEAR[15:0], 3'b0, INITIAL_MONTH[3:0], 2'b0, INITIAL_DAY[3:0]};
        #(CLK_PERIOD);
        i_wb_stb = 0; // Deassert strobe
        #(CLK_PERIOD);
        i_wb_cyc = 0; // Deassert cycle

        // Wait for acknowledgment after write
        wait_for_ack();

        // Read operation
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #(CLK_PERIOD);
        i_wb_stb = 0; // Deassert strobe
        #(CLK_PERIOD);
        i_wb_cyc = 0; // Deassert cycle

        // Wait for acknowledgment after read
        wait_for_ack();

        // Check output data
        if (o_wb_data !== {2'b0, INITIAL_YEAR[15:0], 3'b0, INITIAL_MONTH[3:0], 2'b0, INITIAL_DAY[3:0]}) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Expected: %h, Got: %h", 
                   {2'b0, INITIAL_YEAR[15:0], 3'b0, INITIAL_MONTH[3:0], 2'b0, INITIAL_DAY[3:0]}, o_wb_data);
        end

        // Check stall signal
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal should be 0.");
        end

        // All checks passed
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end

endmodule
