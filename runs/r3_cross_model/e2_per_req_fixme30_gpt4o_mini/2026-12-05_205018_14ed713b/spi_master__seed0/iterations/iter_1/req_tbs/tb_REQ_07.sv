module tb_REQ_07;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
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
    wire ss;
    wire senderr;
    wire charreceived;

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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Reset task
    task reset_dut;
        begin
            rst = 1;
            #10;
            rst = 0;
            #10;
        end
    endtask

    // SPI transaction task
    task spi_transaction(input [WORD_LEN-1:0] tx_data, input bit order, input [1:0] spi_mode);
        begin
            // Set parameters
            wr = 0; // Ensure wr is low initially
            lsbfirst = order;
            mode = spi_mode;
            prescaller = 3'b000; // Prescaler set to 1 for simplicity
            #10; // Wait for setup time

            // Write data to DUT
            data = tx_data;
            wr = 1;
            #10; // Wait for the write to take effect
            wr = 0;

            // Wait for the transaction to complete
            wait(charreceived);
            #10; // Wait for the data to settle
        end
    endtask

    // Check received data
    task check_received_data(input [WORD_LEN-1:0] expected_data, input bit order);
        reg [WORD_LEN-1:0] received_data;
        integer i;
        begin
            // Shift data based on bit order
            if (order) begin // LSB first
                received_data = 0;
                for (i = 0; i < WORD_LEN; i++) begin
                    received_data[i] = mosi; // Sample mosi for LSB first
                    #10; // Wait for clock phase
                end
            end else begin // MSB first
                received_data = 0;
                for (i = WORD_LEN-1; i >= 0; i--) begin
                    received_data[i] = mosi; // Sample mosi for MSB first
                    #10; // Wait for clock phase
                end
            end

            // Check if received data matches expected
            if (received_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_07] Received data mismatch. Expected: %h, Got: %h", expected_data, received_data);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Reset DUT
        reset_dut;

        // Test case: MSB first, MISO = 0
        miso = 0; // Simulate MISO line
        spi_transaction(8'hA5, 0, 2'b00); // Send 0xA5
        check_received_data(8'hA5, 0); // Check if received data matches

        // Test case: MSB first, MISO = 1
        miso = 1; // Simulate MISO line
        spi_transaction(8'hA5, 0, 2'b00); // Send 0xA5
        check_received_data(8'hA5, 0); // Check if received data matches

        // Test case: LSB first, MISO = 0
        miso = 0; // Simulate MISO line
        spi_transaction(8'hA5, 1, 2'b00); // Send 0xA5
        check_received_data(8'hA5, 1); // Check if received data matches

        // Test case: LSB first, MISO = 1
        miso = 1; // Simulate MISO line
        spi_transaction(8'hA5, 1, 2'b00); // Send 0xA5
        check_received_data(8'hA5, 1); // Check if received data matches

        // If all tests pass
        $display("PASS: [REQ_07]");
        $finish;
    end

endmodule
