module tb_REQ_05;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler
    localparam CLK_PERIOD = 10; // Clock period for simulation

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
    reg [WORD_LEN-1:0] data_reg; // Internal register for data
    reg wr;
    reg rd;
    reg [PRESCALLER_SIZE-1:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;

    wire buffempty;
    wire sck;
    wire mosi;
    wire senderr;
    wire charreceived;
    reg ss; // Slave select signal

    // Instantiate the DUT
    spi_master #(.WORD_LEN(WORD_LEN), .PRESCALLER_SIZE(PRESCALLER_SIZE)) dut (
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #CLK_PERIOD;
        rst = 0;

        // Test scenarios
        test_idle_with_data(0, 0); // mode 0, MSB first
        test_idle_with_data(0, 1); // mode 0, LSB first
        test_idle_with_data(1, 0); // mode 1, MSB first
        test_idle_with_data(1, 1); // mode 1, LSB first
        test_idle_with_data(2, 0); // mode 2, MSB first
        test_idle_with_data(2, 1); // mode 2, LSB first
        test_idle_with_data(3, 0); // mode 3, MSB first
        test_idle_with_data(3, 1); // mode 3, LSB first

        $display("PASS: [REQ_05]");
        $finish;
    end

    // Task to test idle state with data
    task test_idle_with_data(input logic [1:0] mode_input, input logic lsbfirst_input);
        begin
            // Prepare inputs
            data_reg = 8'hA5; // Example data
            wr = 1;
            prescaller = 3'b000; // Prescaler value
            lsbfirst = lsbfirst_input;
            mode = mode_input;
            res_senderr = 0;

            // Wait for the reset to settle
            @(posedge clk);
            rst = 0;

            // Write data to the buffer
            @(posedge clk);
            data = data_reg; // Assign data to inout
            wr = 1;

            // Wait for the DUT to process the write
            @(posedge clk);
            wr = 0;

            // Allow time for the DUT to process the write
            @(posedge clk);
            @(posedge clk); // Additional clock cycle for processing

            // Check if the DUT is busy and ss is asserted
            if (dut.ss !== 1'b1) 
                $fatal(1, "FAIL: [REQ_05] ss should be asserted when busy");

            // Check if the input buffer is loaded correctly
            if (dut.mosi !== (lsbfirst ? data_reg[0] : data_reg[WORD_LEN-1])) 
                $fatal(1, "FAIL: [REQ_05] First MOSI bit is incorrect");

            // Check if the prescaler, mode, and lsbfirst are captured correctly
            if (dut.prescaller !== prescaller) 
                $fatal(1, "FAIL: [REQ_05] Prescaler value not captured correctly");
            if (dut.mode !== mode) 
                $fatal(1, "FAIL: [REQ_05] Mode not captured correctly");
            if (dut.lsbfirst !== lsbfirst) 
                $fatal(1, "FAIL: [REQ_05] LSB first setting not captured correctly");

            // Wait for the character to be received
            @(posedge clk);
            if (dut.charreceived !== 1'b1) 
                $fatal(1, "FAIL: [REQ_05] Character not received after transmission");

            // Reset for next test
            @(posedge clk);
            rst = 1;
            @(posedge clk);
            rst = 0;
        end
    endtask

endmodule
