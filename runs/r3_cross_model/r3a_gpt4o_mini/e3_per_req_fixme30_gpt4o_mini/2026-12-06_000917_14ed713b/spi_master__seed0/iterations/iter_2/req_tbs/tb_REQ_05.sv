module tb_REQ_05;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler
    localparam CLK_PERIOD = 10; // Clock period for simulation

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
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
    wire ss; // Slave Select signal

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
        reg [WORD_LEN-1:0] expected_data;
        begin
            // Initialize signals
            expected_data = 8'hA5; // Example data
            wr = 0;
            rd = 0;
            prescaller = 3'b000; // Prescaler value
            lsbfirst = lsbfirst_input;
            mode = mode_input;
            res_senderr = 0;

            // Wait for reset to settle
            @(posedge clk);
            @(posedge clk);

            // Write data to buffer
            @(posedge clk);
            wr = 1; // Assert write
            @(posedge clk);
            wr = 0; // Deassert write

            // Wait for the DUT to process the write
            @(posedge clk);
            @(posedge clk); // Allow time for internal state updates

            // Check if the module transitions to busy and asserts slave select
            if (!ss) begin
                $fatal(1, "FAIL: [REQ_05] Slave Select not asserted.");
            end

            // Check if the prescaler, bit order, and mode are captured correctly
            if (dut.prescallerbuff !== prescaller) begin
                $fatal(1, "FAIL: [REQ_05] Prescaler not captured correctly.");
            end
            if (dut.lsbfirstint !== lsbfirst) begin
                $fatal(1, "FAIL: [REQ_05] Bit order not captured correctly.");
            end
            if (dut.modeint !== mode) begin
                $fatal(1, "FAIL: [REQ_05] Mode not captured correctly.");
            end

            // Check if the input buffer is loaded into the shift register
            // This check is based on the expected output after the transaction
            @(posedge clk);
            if (dut.charreceived) begin
                @(posedge clk); // Wait for the character received signal
                if (mosi !== (lsbfirst ? expected_data[0] : expected_data[WORD_LEN-1])) begin
                    $fatal(1, "FAIL: [REQ_05] First MOSI bit not set correctly.");
                end
            end

            // Wait for the transaction to complete
            @(posedge clk);
            // Additional checks can be added here if needed
        end
    endtask

endmodule
