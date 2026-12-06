module tb_i2c_slave_model;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 16;

    // DUT Signals
    reg scl;
    wire sda; // SDA is now a wire
    reg sda_control; // Control signal for SDA

    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal Signals
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [3:0] mem_addr;

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    assign sda = (sda_control) ? 1'b0 : 1'bz; // Control SDA output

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
        sda_control = 1; // SDA high
        #1; // Delay for stability
        @(posedge scl);
        sda_control = 0; // Start condition
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (dut.state != dut.idle) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Start condition not detected.");

        // Test Stop Condition
        @(posedge scl);
        sda_control = 1; // Stop condition
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (dut.state != dut.idle) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Stop condition not detected.");
    endtask

    task test_address_recognition();
        // Send address bit by bit
        sda_control = 1; // SDA high
        #1; // Delay for stability
        @(posedge scl);
        for (int i = 6; i >= 0; i--) begin
            sda_control = I2C_ADR[i]; // Send address bits
            #1; // Ensure SDA is stable
            @(posedge scl);
        end
        sda_control = 0; // R/W bit (write)
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (dut.state != dut.slave_ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Address not acknowledged.");

        // Send invalid address
        sda_control = 1; // SDA high
        #1; // Delay for stability
        @(posedge scl);
        for (int i = 6; i >= 0; i--) begin
            sda_control = 1'b0; // Invalid address bits
            #1; // Ensure SDA is stable
            @(posedge scl);
        end
        sda_control = 1; // R/W bit (write)
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (dut.state == dut.slave_ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Invalid address acknowledged.");
    endtask

    task test_memory_address_reception();
        // Write memory address
        mem_addr = 8'h05; // Valid address
        sda_control = mem_addr;
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (dut.state != dut.gma_ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Memory address not acknowledged.");

        // Send out of range address
        mem_addr = 8'hFF; // Invalid address
        sda_control = mem_addr;
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (dut.state == dut.gma_ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Out of range address acknowledged.");
    endtask

    task test_data_storage();
        // Write data to memory
        expected_data = 8'hAA; // Data to write
        sda_control = expected_data;
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (mem[mem_addr] != expected_data) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Data not stored correctly.");
    endtask

    task test_read_data_shift();
        // Read data from memory
        sda_control = 1'b1; // Prepare for read
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (sda !== mem[mem_addr]) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Data not shifted out correctly.");
    endtask

    task test_sda_output_control();
        // Check SDA control
        sda_control = 0; // Drive low
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (sda !== 1'b0) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not driven low.");
        sda_control = 1; // Release
        #1; // Ensure SDA is stable
        @(posedge scl);
        if (sda !== 1'bz) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not released.");
    endtask

endmodule
