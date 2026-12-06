module tb_REQ_07;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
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
    reg ss; // Changed to reg to allow assignment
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

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test scenarios
        test_msb_shift_miso_0();
        test_msb_shift_miso_1();
        test_lsb_shift_miso_0();
        test_lsb_shift_miso_1();

        $display("PASS: [REQ_07]");
        $finish;
    end

    // Task to test MSB shift with MISO = 0
    task test_msb_shift_miso_0();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b10101010; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write
        #10;

        // Start transmission
        ss = 0; // Select slave
        #10;

        // Simulate clock cycles
        for (int i = 0; i < WORD_LEN; i++) begin
            #10; // Wait for clock edge
            miso = 0; // MISO = 0
            #10; // Wait for next clock edge
            if (mosi !== data[WORD_LEN-1-i]) begin
                $fatal(1, "FAIL: [REQ_07] MSB shift mismatch with MISO = 0");
            end
        end
        ss = 1; // Deselect slave
    endtask

    // Task to test MSB shift with MISO = 1
    task test_msb_shift_miso_1();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b10101010; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write
        #10;

        // Start transmission
        ss = 0; // Select slave
        #10;

        // Simulate clock cycles
        for (int i = 0; i < WORD_LEN; i++) begin
            #10; // Wait for clock edge
            miso = 1; // MISO = 1
            #10; // Wait for next clock edge
            if (mosi !== data[WORD_LEN-1-i]) begin
                $fatal(1, "FAIL: [REQ_07] MSB shift mismatch with MISO = 1");
            end
        end
        ss = 1; // Deselect slave
    endtask

    // Task to test LSB shift with MISO = 0
    task test_lsb_shift_miso_0();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1; // LSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b10101010; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write
        #10;

        // Start transmission
        ss = 0; // Select slave
        #10;

        // Simulate clock cycles
        for (int i = 0; i < WORD_LEN; i++) begin
            #10; // Wait for clock edge
            miso = 0; // MISO = 0
            #10; // Wait for next clock edge
            if (mosi !== data[i]) begin
                $fatal(1, "FAIL: [REQ_07] LSB shift mismatch with MISO = 0");
            end
        end
        ss = 1; // Deselect slave
    endtask

    // Task to test LSB shift with MISO = 1
    task test_lsb_shift_miso_1();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1; // LSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b10101010; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write
        #10;

        // Start transmission
        ss = 0; // Select slave
        #10;

        // Simulate clock cycles
        for (int i = 0; i < WORD_LEN; i++) begin
            #10; // Wait for clock edge
            miso = 1; // MISO = 1
            #10; // Wait for next clock edge
            if (mosi !== data[i]) begin
                $fatal(1, "FAIL: [REQ_07] LSB shift mismatch with MISO = 1");
            end
        end
        ss = 1; // Deselect slave
    endtask

endmodule
