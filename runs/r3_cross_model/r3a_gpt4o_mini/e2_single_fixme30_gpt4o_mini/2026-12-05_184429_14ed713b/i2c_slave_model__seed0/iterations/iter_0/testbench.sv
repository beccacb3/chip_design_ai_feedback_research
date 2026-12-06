module tb_i2c_slave_model;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 16;

    // DUT Signals
    reg scl;
    reg sda;
    wire sda_out;

    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Internal Signals
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [3:0] mem_addr;
    reg [2:0] state;
    reg [2:0] bit_cnt;
    reg rw; // Read/Write flag

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    assign sda = (state == idle) ? 1'bz : (sda_out ? 1'bz : 1'b0);

    // Test Procedure
    initial begin
        // Initialize memory
        for (int i = 0; i < MEM_SIZE; i++) begin
            mem[i] = 8'hFF; // Initialize memory with 0xFF
        end

        // Start Test
        test_start_stop_detection();
        test_address_recognition();
        test_memory_address_reception();
        test_data_storage();
        test_read_data_shift();
        test_sda_output_control();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_start_stop_detection();
        // Test Start Condition
        sda = 1; #1; // SDA high
        @(posedge scl);
        sda = 0; // Start condition
        @(posedge scl);
        if (state != idle) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Start condition not detected.");

        // Test Stop Condition
        @(posedge scl);
        sda = 1; // Stop condition
        @(posedge scl);
        if (state != idle) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Stop condition not detected.");
    endtask

    task test_address_recognition();
        // Send address
        sda = {I2C_ADR, 1'b0}; // Address + Write
        @(posedge scl);
        if (state != slave_ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Address not acknowledged.");

        // Send invalid address
        sda = 8'b000_0001; // Invalid address
        @(posedge scl);
        if (state == slave_ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Invalid address acknowledged.");
    endtask

    task test_memory_address_reception();
        // Write memory address
        mem_addr = 8'h05; // Valid address
        sda = mem_addr;
        @(posedge scl);
        if (state != gma_ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Memory address not acknowledged.");

        // Send out of range address
        mem_addr = 8'hFF; // Invalid address
        sda = mem_addr;
        @(posedge scl);
        if (state == gma_ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Out of range address acknowledged.");
    endtask

    task test_data_storage();
        // Write data to memory
        expected_data = 8'hAA; // Data to write
        sda = expected_data;
        @(posedge scl);
        if (mem[mem_addr] != expected_data) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Data not stored correctly.");
    endtask

    task test_read_data_shift();
        // Read data from memory
        sda = 1'b1; // Prepare for read
        @(posedge scl);
        if (sda_out != mem[mem_addr]) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Data not shifted out correctly.");
    endtask

    task test_sda_output_control();
        // Check SDA control
        sda = 0; // Drive low
        @(posedge scl);
        if (sda != 0) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not driven low.");
        sda = 1; // Release
        @(posedge scl);
        if (sda !== 1'bz) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not released.");
    endtask

endmodule
