module tb_REQ_11;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    reg [2:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    
    wire buffempty;
    wire sck;
    wire mosi;
    reg ss; // Changed to reg to allow procedural assignment
    wire senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        ss = 1; // Initialize ss to high (deselect slave)
        #10;
        rst = 0;
        #10;

        // Test case for CPOL = 0
        test_cpol_zero();

        // Test case for CPOL = 1
        test_cpol_one();

        // If all tests pass
        $display("PASS: [REQ_11]");
        $finish;
    end

    // Task to test CPOL = 0
    task test_cpol_zero;
        begin
            // Set parameters for CPOL = 0
            mode = 2'b00; // CPOL = 0, CPHA = 0
            prescaller = 3'b000; // Prescaler value
            lsbfirst = 0; // MSB first
            res_senderr = 0; // Reset send error flag

            // Start SPI transaction
            ss = 0; // Select slave
            wr = 1; // Write enable
            data = 8'hA5; // Data to send
            #10; // Wait for a clock cycle
            wr = 0; // Disable write

            // Wait for transmission to complete
            #20;

            // Check sck behavior
            check_sck_behavior(0); // Expect sck to be low initially
            #20; // Wait for some time to observe sck
            check_sck_behavior(1); // Expect sck to be high after some time
            #20; // Wait for some time to observe sck
            check_sck_behavior(0); // Expect sck to be low again
            ss = 1; // Deselect slave
        end
    endtask

    // Task to test CPOL = 1
    task test_cpol_one;
        begin
            // Set parameters for CPOL = 1
            mode = 2'b10; // CPOL = 1, CPHA = 0
            prescaller = 3'b000; // Prescaler value
            lsbfirst = 0; // MSB first
            res_senderr = 0; // Reset send error flag

            // Start SPI transaction
            ss = 0; // Select slave
            wr = 1; // Write enable
            data = 8'h5A; // Data to send
            #10; // Wait for a clock cycle
            wr = 0; // Disable write

            // Wait for transmission to complete
            #20;

            // Check sck behavior
            check_sck_behavior(1); // Expect sck to be high initially
            #20; // Wait for some time to observe sck
            check_sck_behavior(0); // Expect sck to be low after some time
            #20; // Wait for some time to observe sck
            check_sck_behavior(1); // Expect sck to be high again
            ss = 1; // Deselect slave
        end
    endtask

    // Task to check sck behavior
    task check_sck_behavior(input int expected_value);
        begin
            if (sck !== expected_value) begin
                $fatal(1, "FAIL: [REQ_11] sck signal mismatch. Expected: %0d, Got: %0d", expected_value, sck);
            end
        end
    endtask

endmodule
